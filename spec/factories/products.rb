FactoryBot.define do
  factory :product do
    initialize_with { Product.find_or_create_by(code: code) }

    code { %w[PMS RES CHN].sample }
    name { Faker::Commerce.product_name }
    description { Faker::Lorem.paragraph }
    active { true }
    metadata { {} }

    trait :pms do
      code { "PMS" }
      name { "Payment Management System" }
      description { "Complete payment processing and management solution" }
    end

    trait :res do
      code { "RES" }
      name { "Reservation System" }
      description { "Hotel and accommodation reservation platform" }
    end

    trait :chn do
      code { "CHN" }
      name { "Channel Manager" }
      description { "Multi-channel distribution management system" }
    end

    # Status traits
    trait :active do
      active { true }
    end

    trait :inactive do
      active { false }
    end

    # Metadata traits
    trait :with_metadata do
      metadata do
        {
          "version" => "2.0",
          "features" => [ "feature1", "feature2" ],
          "supported_gateways" => [ "pagarme", "stripe" ]
        }
      end
    end
  end
end
