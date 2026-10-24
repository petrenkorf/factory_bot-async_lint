# Changelog

## Unreleased

- Concurrent `FactoryBot.lint` with the `concurrency:` option, linting each
  factory and each factory and trait pair as a separate unit.
- Supports ActiveRecord 6.1 and 7.0, whose connection pool ignores
  `isolation_level`, by handing out connections per fiber inside lint units.
- Returns each unit's connection to the pool even when factory code calls
  `ActiveRecord::Base.connection`, which keeps it leased on ActiveRecord 7.2+.
