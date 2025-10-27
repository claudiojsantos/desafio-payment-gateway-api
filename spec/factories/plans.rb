FactoryBot.define do
  factory :plan do
    sequence(:code) { |n| "plan_#{n}" }
    tenant_id { 1 }
    version { 1 }
    amount_cents { 9900 } # R$ 99.00
    interval { "monthly" }
    active { true }
    metadata { {} }

    product do
      Product.first || association(:product)
    end

    # Traits for different intervals
    trait :daily do
      interval { "daily" }
      amount_cents { 990 } # R$ 9.90/day
    end

    trait :weekly do
      interval { "weekly" }
      amount_cents { 4900 } # R$ 49.00/week
    end

    trait :monthly do
      interval { "monthly" }
      amount_cents { 9900 } # R$ 99.00/month
    end

    trait :yearly do
      interval { "yearly" }
      amount_cents { 99900 } # R$ 999.00/year
    end

    # Status traits
    trait :active do
      active { true }
    end

    trait :inactive do
      active { false }
    end

    # Version traits
    trait :version_1 do
      version { 1 }
    end

    trait :version_2 do
      version { 2 }
    end

    trait :version_3 do
      version { 3 }
    end

    # Metadata traits
    trait :with_metadata do
      metadata do
        {
          "features" => ["feature1", "feature2"],
          "description" => "Premium plan with all features",
          "max_users" => 10
        }
      end
    end

    # Tenant traits
    trait :tenant_1 do
      tenant_id { 1 }
    end

    trait :tenant_2 do
      tenant_id { 2 }
    end

    # Real-world plan examples
    trait :basic do
      code { "basic" }
      amount_cents { 2900 } # R$ 29.00
      interval { "monthly" }
      metadata do
        {
          "features" => ["Basic support", "1 user"],
          "description" => "Perfect for individuals"
        }
      end
    end

    trait :professional do
      code { "professional" }
      amount_cents { 9900 } # R$ 99.00
      interval { "monthly" }
      metadata do
        {
          "features" => ["Priority support", "10 users", "Advanced features"],
          "description" => "Ideal for small teams"
        }
      end
    end

    trait :enterprise do
      code { "enterprise" }
      amount_cents { 29900 } # R$ 299.00
      interval { "monthly" }
      metadata do
        {
          "features" => ["24/7 support", "Unlimited users", "All features", "Custom integration"],
          "description" => "For large organizations"
        }
      end
    end
  end
end
