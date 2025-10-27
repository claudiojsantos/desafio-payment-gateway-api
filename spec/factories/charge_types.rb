FactoryBot.define do
  factory :charge_type do
    sequence(:code) { |n| "charge_type_#{n}" }
    sequence(:name) { |n| "Charge Type #{n}" }
    category { "one_time" }
    description { "A charge type for testing" }
    requires_subscription { false }
    active { true }

    trait :one_time do
      code { "one_time" }
      name { "One-time Payment" }
      category { "one_time" }
      description { "Single one-time payment for products or services" }
      requires_subscription { false }
    end

    trait :subscription_initial do
      code { "subscription_initial" }
      name { "Initial Subscription Payment" }
      category { "recurring" }
      description { "First payment when creating a new subscription" }
      requires_subscription { true }
    end

    trait :subscription_recurring do
      code { "subscription_recurring" }
      name { "Recurring Subscription Payment" }
      category { "recurring" }
      description { "Recurring payment for active subscription cycles" }
      requires_subscription { true }
    end

    trait :installment do
      code { "installment" }
      name { "Installment Payment" }
      category { "installment" }
      description { "Payment split into multiple installments" }
      requires_subscription { false }
    end

    trait :setup_fee do
      code { "setup_fee" }
      name { "Setup Fee" }
      category { "one_time" }
      description { "One-time setup or onboarding fee" }
      requires_subscription { false }
    end

    trait :add_on do
      code { "add_on" }
      name { "Add-on/Upsell" }
      category { "one_time" }
      description { "Additional one-time charge for add-ons or upgrades" }
      requires_subscription { false }
    end

    trait :trial_conversion do
      code { "trial_conversion" }
      name { "Trial Conversion Payment" }
      category { "recurring" }
      description { "First payment after trial period ends" }
      requires_subscription { true }
    end

    trait :usage_based do
      code { "usage_based" }
      name { "Usage-based Payment" }
      category { "one_time" }
      description { "Payment based on metered usage" }
      requires_subscription { false }
    end

    trait :inactive do
      active { false }
    end

    trait :requiring_subscription do
      requires_subscription { true }
    end
  end
end
