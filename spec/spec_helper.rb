require "tmpdir"
require "active_record"
require "factory_bot/async_lint"

Dir[File.join(__dir__, "support/**/*.rb")].each { |f| require f }

# Each lint unit checks out its own connection, and every connection to an
# in-memory SQLite database gets a separate, empty database, so the suite uses
# a database file that all connections share.
unless FactoryBot::AsyncLint::FiberConnections.patch_pool?
  ActiveSupport::IsolatedExecutionState.isolation_level = :fiber
end
database_dir = Dir.mktmpdir("factory_bot-async_lint")
at_exit { FileUtils.remove_entry(database_dir) }
ActiveRecord::Base.establish_connection(
  adapter: "sqlite3",
  database: File.join(database_dir, "test.sqlite3")
)
ActiveRecord::Migration.verbose = false

RSpec.configure do |config|
  config.include ModelMacros

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.before do
    FactoryBot.reload
  end

  config.after do
    drop_defined_tables
  end

  config.order = :random
  Kernel.srand config.seed
end
