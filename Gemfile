source 'https://rubygems.org'

ruby '3.4.12'

rails_version = '~> 8.1.4'

gem 'apitome'
gem 'aws-sdk-s3'
gem 'coderay', '~> 1.1'
gem 'coffee-rails'
gem 'dalli'
gem 'devise'
gem 'devise-encryptable'
gem 'dry-auto_inject'
gem 'dry-container'
gem 'dry-effects'
gem 'dry-monads'
gem 'dry-struct'
gem 'dry-validation'
gem 'haml-rails'
gem 'hbw', path: File.join(File.dirname(__FILE__), 'hbw')
gem 'hydra-keycloak-client'
gem 'i18n-js'
gem 'jbuilder'
gem 'jwt'
gem 'kaminari'
gem 'minipack'
gem 'momentjs-rails', '>= 2.9.0'
gem 'pg', '1.5'
gem 'pry-rails'
gem 'puma', '~> 8.1.4'
gem 'rack', '~> 3.2'

%w[
  actioncable
  actionpack
  actionview
  activemodel
  activerecord
  activesupport
  railties
].each { |gem| gem gem, rails_version }

gem 'connection_pool', '~> 3.0'
gem 'redis', '~> 6.0'
gem 'simple_form'
gem 'sprockets', '~> 4.2'
gem 'sprockets-rails'

group :oracle do
  gem 'ruby-oci8', '2.2.12'
end

group :development do
  gem 'better_errors'
  gem 'binding_of_caller'
  gem 'html2haml'
  gem 'rails_layout'
  gem 'ruby_parser'
  gem 'spring-commands-rspec'
end

group :development, :test, :staging do
  gem 'factory_bot_rails'
  gem 'faker'
  gem 'pry-byebug'
  gem 'rspec_api_documentation', git: 'https://github.com/zipmark/rspec_api_documentation', branch: 'master'
  gem 'rspec_junit_formatter'
  gem 'rspec-mocks'
  gem 'rspec-rails'
  gem 'rubocop'
  gem 'spring'
  gem 'translit'
end

group :test do
  gem 'capybara'
  gem 'capybara-screenshot'
  gem 'database_cleaner'
  gem 'launchy'
  gem 'selenium-webdriver'
  gem 'simplecov'
  gem 'temping'
end
