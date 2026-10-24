# Notes: what's left before release

The code works, but it has only been tested on SQLite and one Rails version.
The name `factory_bot-async_lint` is free on RubyGems.

## Needed before the first push

- [x] **Commit.** The repo is initialized, but every file is still untracked.
- [x] **Repo URLs in the gemspec.** Once the GitHub repo exists, add
      `homepage`, `source_code_uri` and `changelog_uri`.
- [ ] **CI has never run.** The specs have only run locally on Ruby 3.4.
      Expect a fix-up push or two. One likely issue: recent `async` needs
      Ruby 3.3+, so the Ruby 3.2 jobs have to resolve to an older version.

## Needed before calling it 0.1.0

- [ ] **Test with PostgreSQL (the biggest gap).** SQLite never lets another
      fiber run while it waits, so the suite proves units overlap only through
      `sleep`, never through real queries. Add:
  - a CI job with a Postgres service container;
  - a spec where factories run `SELECT pg_sleep(0.1)` and the concurrent lint
    finishes in about 1/N of the sequential time;
  - a rollback check run on separate real connections.
- [ ] **Test more ActiveRecord versions.** The gemspec claims AR 7.0+, but only
      the latest has been tested. Connection leasing changed in 7.2, which is
      exactly what `with_connection` depends on. Add AR 7.0, 7.1, 7.2, 8.0 and
      8.1 to the appraisal matrix.
- [ ] **Validate `concurrency:`.** `concurrency: "4"` crashes with a confusing
      comparison error, and `0` or negative numbers quietly run one at a time.
      Raise an `ArgumentError` unless it's a positive Integer.
- [ ] **Try it in a real Rails app.** Check:
  - `config.active_support.isolation_level = :fiber`;
  - the Rake task from factory_bot's docs;
  - a pool smaller than `concurrency`;
  - whether `Current` attributes or other `Thread.current` state breaks any
    factories.

## Nice to have

- [ ] **Benchmark numbers in the README**, e.g. "N factories with traits: X s
      sequential, Y s at concurrency 4 on pg". That's the gem's whole pitch.
- [ ] **Decide on auto-patching.** The prepend runs as soon as Bundler loads
      the gem. The alternative is an opt-in
      `require "factory_bot/async_lint/patch"`. Decide before release, because
      changing it later breaks users.
- [ ] **Release setup:** RubyGems trusted publishing from GitHub Actions, or
      just `rake release`.
- [ ] **Note in the README that JRuby and TruffleRuby aren't supported.**
