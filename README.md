# devise_xfactor_authentication

Two-factor authentication for [Devise](https://github.com/heartcombo/devise).
After a user signs in with their password, they are sent a one-time code and
must enter it before they can use the app. You decide how the code is
delivered (email, text message, anything else) by writing one method.

This is a fork of
[Houdini/two_factor_authentication](https://github.com/Houdini/two_factor_authentication),
renamed and reworked so that two-factor can be turned on per user.

Requires Devise 4 and Rails 5.0 or newer, including Rails 8.

## Features

- One-time codes sent directly to the user, by a delivery method you write
- Two-factor turned on or off per user (`uses_two_factor` column)
- Configurable code length and how long a code stays valid
- Configurable number of failed attempts before the user is signed out
- "Resend code" link on the code page
- Optional cookie so a trusted browser isn't asked again for a set period

## Installation

Devise must already be installed and set up.

Add the gem to your Gemfile and install it:

```ruby
gem 'devise_xfactor_authentication'
```

```sh
bundle install
```

Run the generator for your Devise model (usually `User`):

```sh
rails generate devise_xfactor_authentication User
rails db:migrate
```

The generator does two things:

1. Adds `:devise_xfactor_authenticatable` to the `devise` line in your model.
2. Creates a migration that adds these columns:

| Column | Type | Purpose |
|---|---|---|
| `second_factor_attempts_count` | integer, default 0 | Failed code attempts |
| `direct_otp` | string | The code most recently sent |
| `direct_otp_sent_at` | datetime | When it was sent (used for expiry) |
| `uses_two_factor` | boolean, default false | Whether this user needs a code |
| `encrypted_otp_secret_key`, `encrypted_otp_secret_key_iv`, `encrypted_otp_secret_key_salt`, `otp_secret_key`, `totp_timestamp` | string / timestamp | Authenticator-app support inherited from the original gem (see below) |

## Setting up your model

```ruby
class User < ApplicationRecord
  devise :devise_xfactor_authenticatable, :database_authenticatable,
         :recoverable, :rememberable, :validatable

  has_one_time_password(encrypted: true)

  # Required: deliver the code. Called after each successful password sign-in
  # (for users who need two-factor) and when "Resend code" is clicked.
  def send_devise_xfactor_authentication_code(code)
    TwoFactorMailer.with(user: self, code: code).code_email.deliver_now
  end

  # Optional: decide who needs a code. The default asks users whose
  # uses_two_factor column is true.
  def need_devise_xfactor_authentication?(request)
    uses_two_factor? && !request.remote_ip.start_with?('10.')
  end
end
```

`send_devise_xfactor_authentication_code` has no default and raises
`NotImplementedError` until you define it.

`uses_two_factor` controls two things: whether the default
`need_devise_xfactor_authentication?` asks for a code, and whether the code
page lets the user straight through. Set it to `true` for each user who
should use two-factor. (Models without the column ask every user.)

## Configuration

Set these in `config/initializers/devise.rb`. The values shown are the
defaults.

```ruby
Devise.setup do |config|
  config.max_login_attempts = 3                  # failed codes before sign-out
  config.direct_otp_length = 6                   # digits in a sent code
  config.direct_otp_valid_for = 5.minutes        # how long a sent code works
  config.remember_otp_session_for_seconds = 0    # e.g. 30.days to skip 2FA on a trusted browser; 0 = always ask
  config.second_factor_resource_id = 'id'        # field used in the remember cookie
  config.delete_cookie_on_logout = false         # true = ask again after sign-out
  config.otp_secret_encryption_key = ''          # only for authenticator apps with encrypted: true
end
```

Most of them can also be set on the model, for example
`self.direct_otp_valid_for = 10.minutes` inside `User`.

Keep `otp_secret_encryption_key` out of your code: load it from Rails
credentials or an environment variable.

## How sign-in works

1. The user signs in with their password as normal.
2. If `need_devise_xfactor_authentication?` returns true, a code is generated,
   saved to `direct_otp`, and passed to `send_devise_xfactor_authentication_code`.
3. Every request outside Devise's own controllers redirects to the code page
   (`/users/devise_xfactor_authentication`) until the code is entered. Non-HTML
   requests get `401 Unauthorized`.
4. A correct code clears `direct_otp` and resets the attempt count, and the
   user goes on to the page they were heading for.
5. A wrong code adds one to `second_factor_attempts_count`. Once it reaches
   `max_login_attempts`, the user is signed out and shown a "contact your
   administrator" page. Reset the count to `0` to let them try again.

## Routes

Added automatically by `devise_for`. For a `User` model:

| Helper | Request | Action |
|---|---|---|
| `user_devise_xfactor_authentication_path` | `GET` | Code entry page |
| `user_devise_xfactor_authentication_path` | `PUT`/`PATCH` | Submit the code (`params[:code]`) |
| `resend_code_user_devise_xfactor_authentication_path` | `GET` | Send a new code |

## Customizing

### Views

Copy the gem's views into your app and edit them:

- `app/views/devise/devise_xfactor_authentication/show.html.erb` (code entry)
- `app/views/devise/devise_xfactor_authentication/max_login_attempts_reached.html.erb`

The form must `PUT` a `code` parameter:

```erb
<%= form_tag([resource_name, :devise_xfactor_authentication], method: :put) do %>
  <%= text_field_tag :code, nil, autocomplete: 'one-time-code' %>
  <%= submit_tag 'Verify' %>
<% end %>

<%= link_to 'Resend code', send("resend_code_#{resource_name}_devise_xfactor_authentication_path") %>
```

### Controller

Subclass the controller and point Devise at it:

```ruby
# config/routes.rb
devise_for :users, controllers: {
  devise_xfactor_authentication: 'users/devise_xfactor_authentication'
}
```

```ruby
# app/controllers/users/devise_xfactor_authentication_controller.rb
class Users::DeviseXfactorAuthenticationController < Devise::DeviseXfactorAuthenticationController
end
```

### Messages

Flash messages use these I18n keys. English, German, Spanish, French and
Russian are included.

```yaml
en:
  devise:
    devise_xfactor_authentication:
      success: "Two factor authentication successful."
      attempt_failed: "Attempt failed."
      does_not_use_two_factor: "Signed in successfully."
      max_login_attempts_reached: "Access completely denied as you have reached your attempts limit"
      contact_administrator: "Please contact your system administrator."
      code_has_been_sent: "Your authentication code has been sent."
```

## Security notes

- **Protect account changes.** Devise's own controllers (registrations,
  passwords) are not blocked while a code is pending, so a user who has only
  entered their password could reach the edit-account page. Block that in
  your registrations controller:

  ```ruby
  class Users::RegistrationsController < Devise::RegistrationsController
    before_action :confirm_two_factor_authenticated, except: [:new, :create, :cancel]

    private

    def confirm_two_factor_authenticated
      return if is_fully_authenticated?

      redirect_to user_devise_xfactor_authentication_path
    end
  end
  ```

  `is_fully_authenticated?` checks the `user` scope only.

- **Keep codes out of logs.** Add `:code` to `config.filter_parameters`;
  Rails' default filters don't match it.

## Authenticator apps (TOTP)

The original gem's authenticator-app support (`generate_totp_secret`,
`provisioning_uri`, `authenticate_totp`, encrypted secrets) is still in the
code, but this fork is built around sent codes and that path is not
maintained or tested here. If a user has an `otp_secret_key`, no code is sent
at sign-in and the code page asks for the authenticator code instead. To
switch it off entirely, define `totp_enabled?` in your model to return
`false`.

## Changes in this fork

- **2.2.25:**
  - Users whose `uses_two_factor` is false are no longer sent a code at
    sign-in. Previously they were sent one unless the app overrode
    `need_devise_xfactor_authentication?`, and the code page then let them
    through anyway.
  - The "Sign out" link on the code page is now a button, so it works on
    Rails 7+ without rails-ujs.
  - The code page shows the "Attempt failed" message.
  - The remember-this-browser cookie is now `HttpOnly`, and `Secure` on HTTPS.
  - Codes are compared in constant time.
  - Removed the unused `randexp` dependency. The gem no longer ships its
    test files.

- **2.2.24:** works with Rails 8 (the route no longer lists `resend_code`
  under `only:`, which Rails 8 rejects); the generator works on Ruby 3.2+.

## License

MIT. See [LICENSE](LICENSE). Originally written by Dmitrii Golub and the
two_factor_authentication contributors.
