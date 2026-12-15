describe FactoryBot::AsyncLint::Linter do
  def lint(**options)
    described_class.new(FactoryBot.factories, **options).lint!
  end

  it "reports the same errors, in the same order, as FactoryBot's linter" do
    define_model "User", name: :string do
      validates :name, presence: true
    end

    define_model "AlwaysValid"

    FactoryBot.define do
      factory :user do
        name { "Yep" }

        trait :unnamed do
          name { nil }
        end

        trait :renamed do
          name { "Yessir" }
        end

        factory :anonymous_user do
          name { nil }

          trait :named do
            name { "Named" }
          end

          trait :still_unnamed
        end
      end

      factory :always_valid
    end

    error_message = <<~ERROR_MESSAGE.strip
      The following factories are invalid:

      * user+unnamed - Validation failed: Name can't be blank (ActiveRecord::RecordInvalid)
      * anonymous_user - Validation failed: Name can't be blank (ActiveRecord::RecordInvalid)
      * anonymous_user+still_unnamed - Validation failed: Name can't be blank (ActiveRecord::RecordInvalid)
      * anonymous_user+unnamed - Validation failed: Name can't be blank (ActiveRecord::RecordInvalid)
    ERROR_MESSAGE

    # Linting compiles factories, so lint uncompiled factories first.
    expect {
      lint traits: true, concurrency: 4
    }.to raise_error FactoryBot::InvalidFactoryError, error_message

    expect {
      FactoryBot::Linter.new(FactoryBot.factories, traits: true).lint!
    }.to raise_error FactoryBot::InvalidFactoryError, error_message

    expect {
      lint traits: true
    }.to raise_error FactoryBot::InvalidFactoryError, error_message
  end

  it "does not lint traits unless asked to" do
    define_model "User", name: :string do
      validates :name, presence: true
    end

    FactoryBot.define do
      factory :user do
        name { "Yep" }

        trait :unnamed do
          name { nil }
        end
      end
    end

    expect { lint concurrency: 2 }.not_to raise_error
  end

  it "rolls back each unit" do
    define_model "User", name: :string do
      validates :name, uniqueness: true
    end

    FactoryBot.define do
      factory :user do
        name { "Same" }

        trait :admin
        trait :guest
      end
    end

    expect { lint traits: true, concurrency: 3 }.not_to raise_error
    expect(User.count).to eq 0
  end

  it "uses the requested strategy" do
    define_model "User", name: :string do
      validates :name, presence: true
    end

    FactoryBot.define do
      factory :user
    end

    expect { lint strategy: :build, concurrency: 2 }.not_to raise_error
    expect { lint strategy: :create, concurrency: 2 }
      .to raise_error FactoryBot::InvalidFactoryError, /\* user - Validation failed/
  end

  it "prints the backtrace for each error when verbose" do
    define_class("InvalidThing") do
      def save!
        raise "invalid"
      end
    end

    FactoryBot.define do
      factory :invalid_thing
    end

    expect {
      lint verbose: true, concurrency: 2
    }.to raise_error(
      FactoryBot::InvalidFactoryError,
      %r{#{__FILE__}:\d*:in ['`](InvalidThing#)?save!'}
    )
  end

  it "lints each factory and trait pair as a separate unit" do
    define_slow_class
    trait_names = (1..6).map { |i| :"trait_#{i}" }

    FactoryBot.define do
      factory :slow_thing do
        trait_names.each { |trait_name| trait(trait_name) {} }
      end
    end

    lint traits: true, strategy: :build, concurrency: 4

    expect(SlowThing.started).to eq 7
    expect(SlowThing.max_running).to eq 4
  end

  it "does not exceed the given concurrency" do
    define_slow_class

    FactoryBot.define do
      factory :slow_thing do
        trait(:a) {}
        trait(:b) {}
      end
    end

    lint traits: true, strategy: :build, concurrency: 2

    expect(SlowThing.started).to eq 3
    expect(SlowThing.max_running).to eq 2
  end

  it "lints one unit at a time with concurrency 1" do
    define_slow_class

    FactoryBot.define do
      factory :slow_thing do
        trait(:a) {}
        trait(:b) {}
      end
    end

    lint traits: true, strategy: :build

    expect(SlowThing.started).to eq 3
    expect(SlowThing.max_running).to eq 1
  end

  it "gives each concurrent unit its own connection" do
    define_slow_class

    FactoryBot.define do
      factory :slow_thing do
        trait(:a) {}
        trait(:b) {}
      end
    end

    # Take the main connection before linting: taken afterwards, it can be one
    # a unit has just returned to the pool.
    main_connection = ActiveRecord::Base.connection
    lint traits: true, strategy: :build, concurrency: 3

    expect(SlowThing.connections.uniq.size).to eq 3
    expect(SlowThing.connections).not_to include(main_connection)
  end

  it "returns unit connections to the pool" do
    define_slow_class
    trait_names = (1..8).map { |i| :"trait_#{i}" }

    FactoryBot.define do
      factory :slow_thing do
        trait_names.each { |trait_name| trait(trait_name) {} }
      end
    end

    ActiveRecord::Base.connection
    busy_before = ActiveRecord::Base.connection_pool.stat[:busy]

    lint traits: true, strategy: :build, concurrency: 4

    expect(ActiveRecord::Base.connection_pool.stat[:busy]).to eq busy_before
  end

  it "shares the thread's connection with fibers outside lint units",
    if: FactoryBot::AsyncLint::FiberConnections.patch_pool? do
    connection = ActiveRecord::Base.connection

    expect(Fiber.new { ActiveRecord::Base.connection }.resume).to equal connection
  end

  it "raises without fiber isolation when ActiveRecord is loaded",
    unless: FactoryBot::AsyncLint::FiberConnections.patch_pool? do
    allow(ActiveSupport::IsolatedExecutionState)
      .to receive(:isolation_level).and_return(:thread)

    define_model "AlwaysValid"

    FactoryBot.define do
      factory :always_valid
    end

    expect {
      lint concurrency: 2
    }.to raise_error ArgumentError, /isolation_level = :fiber/
  end

  def define_slow_class
    define_class("SlowThing") do
      class << self
        attr_accessor :started, :running, :max_running, :connections
      end
      self.started = self.running = self.max_running = 0
      self.connections = []

      define_method(:initialize) do
        self.class.started += 1
        self.class.running += 1
        self.class.max_running = [self.class.max_running, self.class.running].max
        self.class.connections << ActiveRecord::Base.connection
        sleep 0.05
      ensure
        self.class.running -= 1
      end
    end
  end
end
