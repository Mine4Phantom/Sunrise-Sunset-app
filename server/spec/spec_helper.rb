ENV['RACK_ENV'] = 'test'
require 'rack/test'
require 'rspec'
require 'webmock/rspec'
require 'yaml'
require_relative '../app'

# Auto-migrate test database
require 'active_record'
base_dir = File.expand_path('..', __dir__)
config_path = File.join(base_dir, 'config', 'database.yml')
migrations_path = File.join(base_dir, 'db', 'migrate')
ActiveRecord::Base.establish_connection(YAML.load_file(config_path)['test'])
ActiveRecord::Migration.verbose = false
ctx = ActiveRecord::MigrationContext.new(migrations_path, ActiveRecord::SchemaMigration)
if ctx.needs_migration?
  ctx.migrate
end

RSpec.configure do |config|
  config.include Rack::Test::Methods

  def app
    SunriseApp
  end
end
