FactoryBot.define do
  factory :ledger_entry do
    tenant_id { 1 }
    amount_cents { 10000 }
    fee_cents { 250 }
    net_cents { 9750 }
    direction { "debit" }
    occurred_at { Time.current }

    product
    association :source, factory: :payment

    # Direction traits
    trait :debit do
      direction { "debit" }
    end

    trait :credit do
      direction { "credit" }
    end

    # Fee traits
    trait :no_fee do
      fee_cents { 0 }
      net_cents { amount_cents }
    end

    trait :high_fee do
      amount_cents { 10000 }
      fee_cents { 500 }
      net_cents { 9500 }
    end

    # Amount traits
    trait :small_amount do
      amount_cents { 1000 }
      fee_cents { 25 }
      net_cents { 975 }
    end

    trait :large_amount do
      amount_cents { 100000 }
      fee_cents { 2500 }
      net_cents { 97500 }
    end

    # Source type traits
    trait :from_payment do
      association :source, factory: :payment
    end

    trait :from_subscription do
      association :source, factory: :subscription
    end

    trait :from_invoice do
      association :source, factory: :invoice
    end

    # Time-based traits
    trait :today do
      occurred_at { Time.current }
    end

    trait :yesterday do
      occurred_at { 1.day.ago }
    end

    trait :last_week do
      occurred_at { 1.week.ago }
    end

    trait :last_month do
      occurred_at { 1.month.ago }
    end
  end
end
