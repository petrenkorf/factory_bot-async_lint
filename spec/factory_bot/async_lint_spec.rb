describe "FactoryBot.lint with factory_bot-async_lint loaded" do
  before do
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
  end

  it "uses FactoryBot's own linter without concurrency" do
    expect(FactoryBot::Linter).to receive(:new)
      .with(anything, traits: true)
      .and_call_original
    expect(FactoryBot::AsyncLint::Linter).not_to receive(:new)

    expect {
      FactoryBot.lint traits: true
    }.to raise_error FactoryBot::InvalidFactoryError, /user\+unnamed/
  end

  it "uses FactoryBot's own linter, without the concurrency option, for concurrency 1" do
    expect(FactoryBot::Linter).to receive(:new)
      .with(anything, traits: true)
      .and_call_original
    expect(FactoryBot::AsyncLint::Linter).not_to receive(:new)

    expect {
      FactoryBot.lint traits: true, concurrency: 1
    }.to raise_error FactoryBot::InvalidFactoryError, /user\+unnamed/
  end

  it "uses the async linter with concurrency above 1" do
    expect(FactoryBot::AsyncLint::Linter).to receive(:new)
      .with(anything, traits: true, concurrency: 2)
      .and_call_original
    expect(FactoryBot::Linter).not_to receive(:new)

    expect {
      FactoryBot.lint traits: true, concurrency: 2
    }.to raise_error FactoryBot::InvalidFactoryError, /user\+unnamed/
  end

  it "passes selected factories to the async linter" do
    define_model "AlwaysInvalid" do
      validate { errors.add(:base, "is invalid") }
    end

    FactoryBot.define do
      factory :always_invalid
    end

    factories_to_lint = [FactoryBot.factories.find(:user)]

    expect {
      FactoryBot.lint factories_to_lint, concurrency: 2
    }.not_to raise_error
  end

  it "keeps FactoryBot.lint's own options working without concurrency" do
    expect {
      FactoryBot.lint traits: true, strategy: :build, verbose: true
    }.not_to raise_error
  end
end
