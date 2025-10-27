FactoryBot.define do
  factory :payment_method do
    tenant_id { 1 }
    gateway_provider { "pagarme" }
    gateway_token { "pm_#{SecureRandom.hex(8)}" }
    brand { "visa" }
    last4 { "4242" }
    exp_month { 12 }
    exp_year { Time.current.year + 2 }
    default { false }

    customer do
      Customer.first || association(:customer)
    end

    # Traits for different card brands
    trait :visa do
      brand { "visa" }
      last4 { "4242" }
    end

    trait :mastercard do
      brand { "mastercard" }
      last4 { "5555" }
    end

    trait :amex do
      brand { "amex" }
      last4 { "3782" }
    end

    trait :elo do
      brand { "elo" }
      last4 { "6362" }
    end

    # Traits for different gateways
    trait :pagarme do
      gateway_provider { "pagarme" }
    end

    trait :stripe do
      gateway_provider { "stripe" }
    end

    trait :adyen do
      gateway_provider { "adyen" }
    end

    trait :mercadopago do
      gateway_provider { "mercadopago" }
    end

    # Trait for default payment method
    trait :default do
      default { true }
    end

    # Trait for expired card
    trait :expired do
      exp_month { 1 }
      exp_year { Time.current.year - 1 }
    end

    # Trait without gateway token (not synced)
    trait :not_synced do
      gateway_token { nil }
    end
  end
end
