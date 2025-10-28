FactoryBot.define do
  factory :transaction_type do
    sequence(:code) { |n| "tx_type_#{n}" }
    sequence(:name) { |n| "Transaction Type #{n}" }
    direction { 'debit' }
    description { 'A transaction type' }

    trait :auth do
      code { 'auth' }
      name { 'Authorization' }
      direction { 'debit' }
    end

    trait :capture do
      code { 'capture' }
      name { 'Capture' }
      direction { 'debit' }
    end

    trait :refund do
      code { 'refund' }
      name { 'Refund' }
      direction { 'credit' }
    end

    trait :void do
      code { 'void' }
      name { 'Void' }
      direction { 'credit' }
    end
  end
end
