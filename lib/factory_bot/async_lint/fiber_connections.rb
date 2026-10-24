module FactoryBot
  module AsyncLint
    # Before 7.1, ActiveRecord keys connections by thread, so every fiber in a
    # thread would share one connection, and one unit's rollback would roll
    # back the work of the others. Inside lint units, connections are keyed by
    # fiber instead. Everywhere else the pool behaves as usual.
    #
    # ActiveRecord 7.1+ can key connections by fiber itself, with
    # isolation_level = :fiber, so the pool is only patched before that.
    module FiberConnections
      UNIT_KEY = :factory_bot_async_lint_unit

      def self.patch_pool?
        ActiveRecord.version < Gem::Version.new("7.1")
      end

      # Thread#[] is fiber-local, so this only marks the current fiber.
      def self.within_unit
        Thread.current[UNIT_KEY] = true
        yield
      ensure
        Thread.current[UNIT_KEY] = nil
      end

      def self.within_unit?
        Thread.current[UNIT_KEY] == true
      end

      module ConnectionPoolExtension
        private

        def connection_cache_key(owner)
          if FiberConnections.within_unit? && owner.equal?(Thread.current)
            Fiber.current
          else
            super
          end
        end
      end
    end
  end
end

ActiveSupport.on_load(:active_record) do
  next unless FactoryBot::AsyncLint::FiberConnections.patch_pool?

  ActiveRecord::ConnectionAdapters::ConnectionPool.prepend(
    FactoryBot::AsyncLint::FiberConnections::ConnectionPoolExtension
  )
end
