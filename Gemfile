source 'https://rubygems.org'

# Specify your gem's dependencies in devise_xfactor_authentication.gemspec
gemspec

rails_version = ENV["RAILS_VERSION"] || "default"

rails = case rails_version
        when "master"
          {github: "rails/rails"}
        when "default"
          "~> 8.0"
        else
          "~> #{rails_version}"
        end

gem "rails", rails

gem "test-unit", "~> 3.0"

group :test, :development do
  gem 'sqlite3'
end

group :test do
  gem 'rack_session_access'
  gem 'ammeter'
end
