FactoryBot.define do
  factory :payment do
    sequence(:external_id) { |n| "payment_#{n}" }
    tenant_id { 1 }
    amount_cents { 10000 } # R$ 100.00
    currency { "BRL" }
    status { "created" }
    gateway_provider { "pagarme" }
    gateway_charge_id { nil }
    gateway_response { {} }
    metadata { {} }

    customer do
      Customer.first || association(:customer)
    end

    payment_method do
      PaymentMethod.first || association(:payment_method, customer: customer)
    end

    product do
      Product.first || association(:product)
    end

    charge_type { nil }

    # Traits for different statuses
    trait :created do
      status { "created" }
    end

    trait :processing do
      status { "processing" }
    end

    trait :authorized do
      status { "authorized" }
    end

    trait :paid do
      status { "paid" }
      gateway_charge_id { "ch_#{SecureRandom.hex(8)}" }
    end

    trait :failed do
      status { "failed" }
    end

    trait :refunded do
      status { "refunded" }
      gateway_charge_id { "ch_#{SecureRandom.hex(8)}" }
    end

    trait :canceled do
      status { "canceled" }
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

    # Traits for different currencies
    trait :brl do
      currency { "BRL" }
    end

    trait :usd do
      currency { "USD" }
    end

    trait :eur do
      currency { "EUR" }
    end

    # Traits for different charge types
    trait :one_time do
      charge_type { ChargeType.find_by(code: "one_time") || association(:charge_type, :one_time) }
    end

    trait :recurring do
      charge_type { ChargeType.find_by(code: "subscription_recurring") || association(:charge_type, :subscription_recurring) }
    end

    trait :installment do
      charge_type { ChargeType.find_by(code: "installment") || association(:charge_type, :installment) }
    end

    # Trait with gateway sync
    trait :synced do
      gateway_charge_id { "ch_#{SecureRandom.hex(8)}" }
    end

    # Trait with metadata
    trait :with_metadata do
      metadata do
        {
          "order_id" => "ord_123",
          "customer_note" => "VIP customer",
          "campaign" => "black_friday"
        }
      end
    end
  end
end
