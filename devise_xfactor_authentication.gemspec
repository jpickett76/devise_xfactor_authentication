# -*- encoding: utf-8 -*-
$:.push File.expand_path("../lib", __FILE__)
require "devise_xfactor_authentication/version"

Gem::Specification.new do |s|
  s.name        = "devise_xfactor_authentication"
  s.version     = DeviseXfactorAuthentication::VERSION.dup
  s.license     = "MIT"
  s.authors     = ["Jonathon Pickett"]
  s.email       = ["jpickett76@gmail.com"]
  s.homepage    = "https://github.com/jpickett76/devise_xfactor_authentication"
  s.summary     = %q{Per-user two-factor authentication for Devise}
  s.description = <<-EOF
    Two-factor authentication for Devise. After signing in with a password,
    users who have two-factor turned on are sent a one-time code, delivered
    by a method you write (email, text message, or anything else), and must
    enter it before continuing. Forked from Houdini/two_factor_authentication.
  EOF

  s.files         = Dir["{app,config,lib}/**/*", "LICENSE", "README.md", "CHANGELOG.md"]
  s.require_paths = ["lib"]

  s.add_runtime_dependency 'rails', '>= 5.0'
  s.add_runtime_dependency 'devise', '>= 4'
  s.add_runtime_dependency 'rotp', '>= 6.0.0'
  s.add_runtime_dependency 'encryptor', '>= 3.0.0'

  s.add_development_dependency 'bundler', '>= 2'
  s.add_development_dependency 'rake', '>= 13'
  s.add_development_dependency 'rspec-rails', '>= 6.0'
  s.add_development_dependency 'capybara', '>= 3'
  s.add_development_dependency 'pry', '>= 0.14'
  s.add_development_dependency 'timecop', '>= 0.9'
end
