require_relative "lib/factory_bot/async_lint/version"

Gem::Specification.new do |s|
  s.name = "factory_bot-async_lint"
  s.version = FactoryBot::AsyncLint::VERSION
  s.summary = "Concurrent FactoryBot.lint using fibers and the async gem."
  s.description = "Lints each factory, and each factory and trait pair, as " \
                  "a separate unit of work running concurrently on fibers " \
                  "managed by the async gem."

  s.files = Dir.glob("lib/**/*") + %w[LICENSE README.md CHANGELOG.md]
  s.require_path = "lib"
  s.required_ruby_version = ">= 3.1.0"

  s.authors = ["Petris Fernandes"]
  s.email = ["petrisrf@gmail.com"]
  s.license = "MIT"

  s.homepage = "https://github.com/petrenkorf/factory_bot-async_lint"

  s.metadata = {
    "changelog_uri" => "#{s.homepage}/blob/main/CHANGELOG.md",
    "source_code_uri" => s.homepage,
    "rubygems_mfa_required" => "true"
  }

  s.add_dependency("activesupport", ">= 6.1")
  s.add_dependency("async", "~> 1.32", ">= 1.32.1")
  s.add_dependency("factory_bot", ">= 6.4", "< 7")

  s.add_development_dependency("activerecord", ">= 6.1")
  s.add_development_dependency("appraisal")
  s.add_development_dependency("rake")
  s.add_development_dependency("rspec")
  s.add_development_dependency("sqlite3")
  s.add_development_dependency("standard")
end
