# factory_bot < 6.5 does not load ActiveSupport itself before using it.
require "active_support"
require "factory_bot"
require "async"
require "async/semaphore"
require "factory_bot/async_lint/version"
require "factory_bot/async_lint/fiber_connections"
require "factory_bot/async_lint/linter"

module FactoryBot
  module AsyncLint
    # Same arguments as FactoryBot.lint, plus:
    #   concurrency: 4 - to lint up to 4 factories/traits at once
    def self.lint(*args)
      options = args.extract_options!
      factories_to_lint = args[0] || FactoryBot.factories
      Linter.new(factories_to_lint, **options).lint!
    end

    # Sends FactoryBot.lint calls with concurrency above 1 to AsyncLint, and
    # everything else to FactoryBot's own linter.
    module LintExtension
      def lint(*args)
        options = args.extract_options!
        concurrency = options.delete(:concurrency) || 1

        if concurrency > 1
          AsyncLint.lint(*args, **options, concurrency: concurrency)
        else
          super(*args, **options)
        end
      end
    end
  end

  singleton_class.prepend(AsyncLint::LintExtension)
end
