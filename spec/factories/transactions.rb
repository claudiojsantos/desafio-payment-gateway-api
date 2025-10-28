FactoryBot.define do
  factory :transaction do
    tenant_id { 1 }
    kind { "auth" }
    status { "pending" }
    raw { {} }

    payment
    product

    trait :auth do
      kind { "auth" }
    end

    trait :capture do
      kind { "capture" }
    end

    trait :refund do
      kind { "refund" }
    end

    trait :void do
      kind { "void" }
    end

    trait :pending do
      status { "pending" }
    end

    trait :approved do
      status { "approved" }
    end

    trait :declined do
      status { "declined" }
    end

    trait :error do
      status { "error" }
    end

    trait :canceled do
      status { "canceled" }
    end

    trait :with_pagarme do
      pagarme_tx_id { "tx_#{SecureRandom.hex(16)}" }
    end

    trait :with_raw_response do
      raw do
        {
          "id" => "tx_#{SecureRandom.hex(8)}",
          "amount" => 10000,
          "status" => "approved",
          "gateway_response" => {
            "code" => "00",
            "message" => "Transaction approved"
          }
        }
      end
    end
  end
end
