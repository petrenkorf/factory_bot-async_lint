module FactoryBot
  module AsyncLint
    class Linter
      FactoryError = FactoryBot::Linter::FactoryError
      FactoryTraitError = FactoryBot::Linter::FactoryTraitError

      def initialize(factories, strategy: :create, traits: false, verbose: false, concurrency: 1)
        @factories_to_lint = factories
        @factory_strategy = strategy
        @traits = traits
        @verbose = verbose
        @concurrency = concurrency
        @errors = calculate_errors
      end

      def lint!
        if errors.any?
          raise InvalidFactoryError, error_message
        end
      end

      private

      attr_reader :factories_to_lint, :factory_strategy, :errors

      def calculate_errors
        units = lint_units

        results =
          if @concurrency > 1
            lint_concurrently(units)
          else
            units.map { |factory, trait_name| lint_unit(factory, trait_name) }
          end

        results.compact
      end

      # Each factory, and each (factory, trait) pair when linting traits, is an
      # independent unit of work. Units are ordered so that a factory's own
      # error is reported before the errors of its traits.
      def lint_units
        factories_to_lint.flat_map do |factory|
          units = [[factory, nil]]
          if @traits
            compile_for_traits(factory)
            factory.definition.defined_traits.each do |trait|
              units << [factory, trait.name]
            end
          end
          units
        end
      end

      # Compiling adds inherited and enum traits to the definition. A compile
      # error is reported by the factory's own unit, so it is ignored here.
      def compile_for_traits(factory)
        factory.compile
      rescue
        nil
      end

      def lint_concurrently(units)
        ensure_fiber_isolation

        Sync do |task|
          semaphore = Async::Semaphore.new(@concurrency, parent: task)

          units
            .map { |factory, trait_name| semaphore.async { lint_unit_in_fiber(factory, trait_name) } }
            .map(&:wait)
        end
      end

      def lint_unit_in_fiber(factory, trait_name)
        FiberConnections.within_unit do
          lint_unit(factory, trait_name)
        ensure
          release_connection
        end
      end

      # On ActiveRecord 7.2+, code that calls ActiveRecord::Base.connection
      # keeps the connection leased to this fiber after with_connection
      # returns, so the unit's fiber gives it back explicitly.
      def release_connection
        ActiveRecord::Base.connection_pool.release_connection if defined?(ActiveRecord::Base)
      end

      # With the default :thread isolation every fiber shares one connection,
      # so one unit's rollback would roll back the work of the others.
      def ensure_fiber_isolation
        return unless defined?(ActiveRecord::Base)
        return if FiberConnections.patch_pool?
        return if ActiveSupport::IsolatedExecutionState.isolation_level == :fiber

        raise ArgumentError, "Linting with concurrency requires " \
          "ActiveSupport::IsolatedExecutionState.isolation_level = :fiber " \
          "(config.active_support.isolation_level = :fiber in Rails)."
      end

      def lint_unit(factory, trait_name)
        in_transaction { FactoryBot.public_send(factory_strategy, factory.name, *trait_name) }
        nil
      rescue => e
        if trait_name
          FactoryTraitError.new(e, factory, trait_name)
        else
          FactoryError.new(e, factory)
        end
      end

      def error_message
        lines = errors.map(&error_message_type)

        <<~ERROR_MESSAGE.strip
          The following factories are invalid:

          #{lines.join("\n")}
        ERROR_MESSAGE
      end

      def error_message_type
        if @verbose
          :verbose_message
        else
          :message
        end
      end

      def in_transaction
        if defined?(ActiveRecord::Base)
          # Return the connection afterwards if this fiber had to check one
          # out, so concurrent units don't exhaust the pool.
          ActiveRecord::Base.connection_pool.with_connection do
            ActiveRecord::Base.transaction(joinable: false) do
              yield
              raise ActiveRecord::Rollback
            end
          end
        else
          yield
        end
      end
    end
  end
end
