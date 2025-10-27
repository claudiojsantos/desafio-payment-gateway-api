FactoryBot.define do
  factory :invoice_status do
    sequence(:code) { |n| "inv_status_#{n}" }
    sequence(:name) { |n| "Invoice Status #{n}" }
    category { 'open' }
    description { 'An invoice status' }
    payable { true }

    # Traits for actual Invoice statuses aligned with Invoice model
    trait :draft do
      code { 'draft' }
      name { 'Draft' }
      category { 'open' }
      description { 'Invoice is in draft state, not yet finalized' }
      payable { true }
    end

    trait :pending do
      code { 'pending' }
      name { 'Pending' }
      category { 'open' }
      description { 'Invoice is pending payment' }
      payable { true }
    end

    trait :paid do
      code { 'paid' }
      name { 'Paid' }
      category { 'closed' }
      description { 'Invoice has been paid' }
      payable { false }
    end

    trait :overdue do
      code { 'overdue' }
      name { 'Overdue' }
      category { 'open' }
      description { 'Invoice payment is overdue' }
      payable { true }
    end

    trait :canceled do
      code { 'canceled' }
      name { 'Canceled' }
      category { 'canceled' }
      description { 'Invoice has been canceled' }
      payable { false }
    end
  end
end
