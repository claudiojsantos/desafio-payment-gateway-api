FactoryBot.define do
  factory :dunning_attempt do
    attempt_no { 1 }
    scheduled_for { 2.days.from_now }
    status { "pending" }
    reason { nil }

    subscription
    invoice

    # Status traits
    trait :pending do
      status { "pending" }
      reason { nil }
    end

    trait :processing do
      status { "processing" }
      reason { nil }
    end

    trait :completed do
      status { "completed" }
      reason { "Payment successful" }
    end

    trait :failed do
      status { "failed" }
      reason { "Card declined" }
    end

    trait :canceled do
      status { "canceled" }
      reason { "Subscription canceled by customer" }
    end

    # Timing traits
    trait :overdue do
      status { "pending" }
      scheduled_for { 2.days.ago }
    end

    trait :upcoming do
      status { "pending" }
      scheduled_for { 3.days.from_now }
    end

    trait :today do
      scheduled_for { Time.current }
    end

    # Attempt number traits
    trait :first_attempt do
      attempt_no { 1 }
      scheduled_for { Time.current }
    end

    trait :second_attempt do
      attempt_no { 2 }
      scheduled_for { 2.days.from_now }
    end

    trait :third_attempt do
      attempt_no { 3 }
      scheduled_for { 7.days.from_now }
    end

    trait :final_attempt do
      attempt_no { 3 }
      scheduled_for { 7.days.from_now }
      reason { "Final dunning attempt" }
    end
  end
end
