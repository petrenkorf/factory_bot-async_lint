# factory_bot-async_lint

Concurrent `FactoryBot.lint`. Each factory, and each factory and trait pair
when linting traits, is linted as a separate unit of work, and up to
`concurrency` units run at once on fibers managed by the [async][] gem.

[async]: https://github.com/socketry/async

## Installation

```ruby
# Gemfile
group :development, :test do
  gem "factory_bot-async_lint"
end
```

Bundler requires `factory_bot/async_lint` automatically. Without Bundler,
require it after `factory_bot`.

## Usage

Pass `concurrency:` to `FactoryBot.lint`:

```ruby
FactoryBot.lint traits: true, concurrency: 4
```

Without `concurrency:`, or with `concurrency: 1`, `FactoryBot.lint` uses
factory\_bot's own linter, unchanged. All other options (`traits:`,
`strategy:`, `verbose:` and selecting factories) work as usual.

To use the gem's linter without going through `FactoryBot.lint`:

```ruby
FactoryBot::AsyncLint.lint traits: true, concurrency: 4
```

## Requirements

### Fiber isolation with ActiveRecord

Each unit runs in its own transaction that is rolled back, so each unit needs
its own database connection. Enable fiber isolation, or linting with
concurrency raises an `ArgumentError`:

```ruby
# config/environments/test.rb
config.active_support.isolation_level = :fiber
```

Keep `concurrency` at or below the size of your connection pool.

Because units use their own connections, they are not nested inside a
transaction opened around `FactoryBot.lint`.

### When it is faster

Fibers run concurrently, not in parallel. Linting only gets faster when units
spend time waiting on I/O that Ruby's fiber scheduler can switch away from,
for example database queries through an adapter that supports it (such as
`pg`). With SQLite, or factories that spend most of their time in Ruby code,
expect no speedup.

### Things to check in your factories

- Code that keeps state in `Thread.current[]` sees a separate copy in each
  fiber.
- Sequences are shared, so the values each factory receives vary between runs.
- Callbacks that rely on ordering, or that use locks, may behave differently.

## Compatibility

- Ruby 3.2+
- factory\_bot 6.4 to 6.x
- ActiveSupport / ActiveRecord 7.0+
- async 1.32.1+ (1.x)

## Development

```sh
bundle install
bundle exec rake                # specs + standard
bundle exec appraisal install
bundle exec appraisal rspec     # specs against each factory_bot version
```

## License

MIT. See [LICENSE](LICENSE).
