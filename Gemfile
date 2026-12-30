source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "1.7.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Bundle and transpile JavaScript [https://github.com/rails/jsbundling-rails]
gem "jsbundling-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Bundle and process CSS [https://github.com/rails/cssbundling-rails]
gem "cssbundling-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1.22"

# Flexible authentication solution for Rails [https://github.com/heartcombo/devise]
gem "devise"
gem "devise_invitable"
# Sign in with Google [https://github.com/zquestz/omniauth-google-oauth2]
gem "omniauth-google-oauth2"
# Only lets OmniAuth start with a POST that carries the CSRF token.
gem "omniauth-rails_csrf_protection"
# Checks the ID tokens of Google One Tap.
gem "jwt"
# Lets the React front end (ssn-front) call /api from its own origin.
gem "rack-cors"
gem "pretender"
gem "pundit"
gem "friendly_id"
gem "acts_as_list"
gem "paper_trail"
# Keeps each sede's data apart: users, guards, services... belong to a headquarter.
gem "acts_as_tenant"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
# Admin page to inspect, retry and discard background jobs, mounted at /jobs for super admins
gem "mission_control-jobs"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false
gem "csv"
# Web Push notifications to users' browsers and phones (mentions in comments).
gem "web-push"
gem "prawn"
gem "prawn-table"
gem "prawn-svg"

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 2.3"
gem "ruby-vips", "~> 2.0"
gem "aws-sdk-s3", require: false
# bundler-audit checks our dependencies for vulnerabilities
gem "bundler-audit"
gem "prism", ">= 2.3.0"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Colorized pretty printing in console [https://github.com/amazing-print/amazing_print]
  gem "amazing_print"

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # Preview emails in the browser instead of sending them [https://github.com/ryanb/letter_opener]
  gem "letter_opener"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"
  gem "faker"
  gem "simplecov", require: false
  gem "minitest-reporters"
  # Object#stub, which Minitest 6 moved out of minitest itself.
  gem "minitest-mock"
  # Checks the API responses against config/openapi.yaml.
  gem "committee-rails"
end

gem "honeybadger", "~> 6.10"
