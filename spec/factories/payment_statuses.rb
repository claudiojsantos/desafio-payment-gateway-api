FactoryBot.define do
  factory :payment_status do
    sequence(:code) { |n| "status_#{n}" }
    sequence(:name) { |n| "Status #{n}" }
    category { 'pending' }
    description { 'A payment status' }
    final_state { false }

    trait :created do
      code { 'created' }
      name { 'Created' }
      category { 'pending' }
      final_state { false }
    end

    trait :processing do
      code { 'processing' }
      name { 'Processing' }
      category { 'pending' }
      final_state { false }
    end

    trait :authorized do
      code { 'authorized' }
      name { 'Authorized' }
      category { 'pending' }
      final_state { false }
    end

    trait :paid do
      code { 'paid' }
      name { 'Paid' }
      category { 'success' }
      final_state { true }
    end

    trait :failed do
      code { 'failed' }
      name { 'Failed' }
      category { 'failed' }
      final_state { true }
    end

    trait :refunded do
      code { 'refunded' }
      name { 'Refunded' }
      category { 'reversed' }
      final_state { true }
    end

    trait :canceled do
      code { 'canceled' }
      name { 'Canceled' }
      category { 'failed' }
      final_state { true }
    end
  end
end
