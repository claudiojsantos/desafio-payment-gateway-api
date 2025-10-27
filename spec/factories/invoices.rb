FactoryBot.define do
  factory :invoice do
    sequence(:external_id) { |n| "inv_#{n}" }
    tenant_id { 1 }
    amount_cents { 10000 }
    status { "pending" }
    due_date { 7.days.from_now }
    billing_period { "#{Date.today.year}-#{Date.today.month.to_s.rjust(2, '0')}" }

    customer
    subscription { association(:subscription, customer: customer) }
    product

    trait :draft do
      status { "draft" }
    end

    trait :pending do
      status { "pending" }
    end

    trait :paid do
      status { "paid" }
    end

    trait :canceled do
      status { "canceled" }
    end

    trait :overdue do
      status { "overdue" }
      due_date { 5.days.ago }
    end

    trait :due_soon do
      due_date { 3.days.from_now }
    end

    trait :past_due do
      status { "pending" }
      due_date { 5.days.ago }
    end

    trait :consolidated do
      consolidated_invoice { association(:consolidated_invoice, customer: customer) }
    end

    trait :with_pagarme do
      pagarme_charge_id { "ch_#{SecureRandom.hex(16)}" }
    end

    trait :with_metadata do
      after(:build) do |invoice|
        invoice.set_metadata(:source, "api")
        invoice.set_metadata(:payment_method, "credit_card")
      end
    end

    trait :high_value do
      amount_cents { 100_000 }
    end

    trait :low_value do
      amount_cents { 1000 }
    end
  end
end
