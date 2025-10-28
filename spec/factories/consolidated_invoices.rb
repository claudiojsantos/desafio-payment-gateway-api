FactoryBot.define do
  factory :consolidated_invoice do
    sequence(:external_id) { |n| "cons_inv_#{n}" }
    tenant_id { 1 }
    total_amount_cents { 10000 }
    status { "pending" }
    due_date { 7.days.from_now }
    billing_period { "#{Date.today.year}-#{Date.today.month.to_s.rjust(2, '0')}" }

    customer

    trait :pending do
      status { "pending" }
    end

    trait :paid do
      status { "paid" }
    end

    trait :failed do
      status { "failed" }
    end

    trait :canceled do
      status { "canceled" }
    end

    trait :void do
      status { "void" }
    end

    trait :with_pagarme do
      pagarme_charge_id { "ch_#{SecureRandom.hex(16)}" }
    end

    trait :high_value do
      total_amount_cents { 100_000 }
    end

    trait :low_value do
      total_amount_cents { 1000 }
    end

    trait :due_soon do
      due_date { 3.days.from_now }
    end

    trait :past_due do
      status { "pending" }
      due_date { 5.days.ago }
    end

    trait :with_metadata do
      metadata do
        {
          "invoice_count" => 3,
          "product_codes" => [ "PMS", "RES" ],
          "notes" => "Consolidated billing"
        }
      end
    end
  end
end
