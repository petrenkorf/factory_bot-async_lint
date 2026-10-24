# Rails 6.1 and 7.0 predate changes in newer Rubies and concurrent-ruby.
LEGACY_RAILS_GEMS = %w[base64 benchmark bigdecimal drb logger mutex_m].freeze

appraise "rails-6.1" do
  gem "activerecord", "~> 6.1.0"
  gem "sqlite3", "~> 1.4"
  gem "concurrent-ruby", "< 1.3.5"
  LEGACY_RAILS_GEMS.each { |name| gem name }
end

appraise "rails-7.0" do
  gem "activerecord", "~> 7.0.0"
  gem "sqlite3", "~> 1.4"
  gem "concurrent-ruby", "< 1.3.5"
  LEGACY_RAILS_GEMS.each { |name| gem name }
end

appraise "rails-7.1" do
  gem "activerecord", "~> 7.1.0"
  gem "sqlite3", "~> 1.4"
end

appraise "rails-7.2" do
  gem "activerecord", "~> 7.2.0"
end

appraise "rails-8.0" do
  gem "activerecord", "~> 8.0.0"
end

appraise "rails-8.1" do
  gem "activerecord", "~> 8.1.0"
end

appraise "factory_bot-6.4" do
  gem "factory_bot", "~> 6.4.0"
end

appraise "factory_bot-6.5" do
  gem "factory_bot", "~> 6.5.0"
end
