FactoryBot.define do
  factory :customer do
    sequence(:external_ref) { |n| "customer_ref_#{n}" }
    doc_number { Faker::IdNumber.brazilian_citizen_number(formatted: false) }
    tenant_id { 1 }
    gateway_provider { "pagarme" }
    gateway_customer_id { "cus_#{SecureRandom.hex(8)}" }
    email { Faker::Internet.email }
    name { Faker::Name.name }
    phone { Faker::PhoneNumber.cell_phone_in_e164 }
    metadata { {} }

    trait :with_cpf do
      doc_number { Faker::IdNumber.brazilian_citizen_number(formatted: false) }
    end

    trait :with_cnpj do
      doc_number { Faker::Company.brazilian_company_number(formatted: false) }
    end

    trait :pagarme do
      gateway_provider { "pagarme" }
      gateway_customer_id { "cus_pagarme_#{SecureRandom.hex(8)}" }
    end

    trait :stripe do
      gateway_provider { "stripe" }
      gateway_customer_id { "cus_stripe_#{SecureRandom.alphanumeric(14)}" }
    end

    trait :adyen do
      gateway_provider { "adyen" }
      gateway_customer_id { "adyen_#{SecureRandom.hex(10)}" }
    end

    trait :mercadopago do
      gateway_provider { "mercadopago" }
      gateway_customer_id { "mp_#{SecureRandom.hex(8)}" }
    end

    trait :unsynced do
      gateway_customer_id { nil }
    end

    trait :with_metadata do
      metadata do
        {
          "source" => "website",
          "campaign" => "summer2025",
          "utm_source" => "google",
          "utm_medium" => "cpc"
        }
      end
    end

    trait :tenant_1 do
      tenant_id { 1 }
    end

    trait :tenant_2 do
      tenant_id { 2 }
    end

    trait :individual do
      name { Faker::Name.name }
      doc_number { Faker::IdNumber.brazilian_citizen_number(formatted: false) }
      email { Faker::Internet.email }
      phone { Faker::PhoneNumber.cell_phone_in_e164 }
    end

    trait :company do
      name { Faker::Company.name }
      doc_number { Faker::Company.brazilian_company_number(formatted: false) }
      email { "contato@#{Faker::Internet.domain_name}" }
      phone { Faker::PhoneNumber.cell_phone_in_e164 }
    end
  end
end
