FactoryBot.define do
  factory :gateway_status_mapping do
    gateway_provider { 'pagarme' }
    entity_type { 'Payment' }
    sequence(:gateway_status) { |n| "gateway_status_#{n}" }
    sequence(:canonical_status) { |n| "canonical_status_#{n}" }
    notes { nil }

    # Gateway provider traits
    trait :pagarme_payment do
      gateway_provider { 'pagarme' }
      entity_type { 'Payment' }
    end

    trait :pagarme_subscription do
      gateway_provider { 'pagarme' }
      entity_type { 'Subscription' }
    end

    trait :pagarme_invoice do
      gateway_provider { 'pagarme' }
      entity_type { 'Invoice' }
    end

    trait :stripe_payment do
      gateway_provider { 'stripe' }
      entity_type { 'Payment' }
    end

    trait :stripe_subscription do
      gateway_provider { 'stripe' }
      entity_type { 'Subscription' }
    end

    trait :adyen_payment do
      gateway_provider { 'adyen' }
      entity_type { 'Payment' }
    end

    trait :mercadopago_payment do
      gateway_provider { 'mercadopago' }
      entity_type { 'Payment' }
    end

    # Status mapping traits - Payment
    trait :paid_mapping do
      gateway_status { 'paid' }
      canonical_status { 'paid' }
    end

    trait :succeeded_mapping do
      gateway_status { 'succeeded' }
      canonical_status { 'paid' }
    end

    trait :authorized_mapping do
      gateway_status { 'authorized' }
      canonical_status { 'authorized' }
    end

    trait :failed_mapping do
      gateway_status { 'failed' }
      canonical_status { 'failed' }
    end

    trait :refunded_mapping do
      gateway_status { 'refunded' }
      canonical_status { 'refunded' }
    end

    # Status mapping traits - Subscription
    trait :active_subscription_mapping do
      entity_type { 'Subscription' }
      gateway_status { 'active' }
      canonical_status { 'active' }
    end

    trait :canceled_subscription_mapping do
      entity_type { 'Subscription' }
      gateway_status { 'canceled' }
      canonical_status { 'canceled' }
    end

    # Notes trait
    trait :with_notes do
      notes { 'Custom mapping notes explaining the status translation' }
    end
  end
end
