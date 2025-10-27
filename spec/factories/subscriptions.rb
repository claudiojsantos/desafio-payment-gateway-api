FactoryBot.define do
  factory :subscription do
    sequence(:external_id) { |n| "sub_#{n}" }
    tenant_id { 1 }
    status { "active" }
    gateway_provider { "pagarme" }
    current_period_start { Time.current }
    current_period_end { 30.days.from_now }

    customer
    plan
    product

    trait :pending do
      status { "pending" }
    end

    trait :active do
      status { "active" }
    end

    trait :inactive do
      status { "inactive" }
    end

    trait :suspended do
      status { "suspended" }
    end

    trait :canceled do
      status { "canceled" }
    end

    trait :pagarme do
      gateway_provider { "pagarme" }
      gateway_subscription_id { "sub_#{SecureRandom.hex(16)}" }
    end

    trait :stripe do
      gateway_provider { "stripe" }
      gateway_subscription_id { "sub_#{SecureRandom.hex(12)}" }
    end

    trait :adyen do
      gateway_provider { "adyen" }
      gateway_subscription_id { "sub_#{SecureRandom.hex(16)}" }
    end

    trait :mercadopago do
      gateway_provider { "mercadopago" }
      gateway_subscription_id { "sub_#{SecureRandom.hex(16)}" }
    end

    trait :period_ending_soon do
      current_period_end { 3.days.from_now }
    end

    trait :period_expired do
      current_period_start { 60.days.ago }
      current_period_end { 30.days.ago }
    end

    trait :with_metadata do
      after(:build) do |subscription|
        subscription.set_metadata(:trial_days, 14)
        subscription.set_metadata(:source, "website")
      end
    end
  end
end
