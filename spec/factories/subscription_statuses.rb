FactoryBot.define do
  factory :subscription_status do
    sequence(:code) { |n| "sub_status_#{n}" }
    sequence(:name) { |n| "Subscription Status #{n}" }
    category { 'active' }
    description { 'A subscription status' }
    billable { true }

    trait :pending do
      code { 'pending' }
      name { 'Pending' }
      category { 'pending' }
      billable { false }
    end

    trait :active do
      code { 'active' }
      name { 'Active' }
      category { 'active' }
      billable { true }
    end

    trait :inactive do
      code { 'inactive' }
      name { 'Inactive' }
      category { 'inactive' }
      billable { false }
    end

    trait :suspended do
      code { 'suspended' }
      name { 'Suspended' }
      category { 'suspended' }
      billable { false }
    end

    trait :canceled do
      code { 'canceled' }
      name { 'Canceled' }
      category { 'canceled' }
      billable { false }
    end
  end
end
