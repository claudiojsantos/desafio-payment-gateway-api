FactoryBot.define do
  factory :webhook_event do
    tenant_id { 1 }
    kind { "charge.paid" }
    signature { "sha256=#{SecureRandom.hex(32)}" }
    payload do
      {
        event: kind,
        data: {
          id: "evt_#{SecureRandom.hex(8)}",
          object: "event",
          created_at: Time.current.iso8601
        }
      }
    end
    processed_at { nil }
    sequence(:idempotency_key) { |n| "idp_#{n}_#{SecureRandom.hex(8)}" }

    product

    # Gateway-specific event traits
    trait :pagarme_charge_paid do
      kind { "charge.paid" }
      payload do
        {
          event: "charge.paid",
          data: {
            id: "ch_#{SecureRandom.hex(16)}",
            status: "paid",
            amount: 10000,
            paid_amount: 10000,
            currency: "BRL",
            customer: { id: "cus_#{SecureRandom.hex(8)}" }
          }
        }
      end
    end

    trait :pagarme_charge_refunded do
      kind { "charge.refunded" }
      payload do
        {
          event: "charge.refunded",
          data: {
            id: "ch_#{SecureRandom.hex(16)}",
            status: "refunded",
            amount: 10000,
            refunded_amount: 10000
          }
        }
      end
    end

    trait :pagarme_subscription_created do
      kind { "subscription.created" }
      payload do
        {
          event: "subscription.created",
          data: {
            id: "sub_#{SecureRandom.hex(16)}",
            status: "active",
            plan: { id: "plan_#{SecureRandom.hex(8)}" },
            customer: { id: "cus_#{SecureRandom.hex(8)}" }
          }
        }
      end
    end

    trait :pagarme_subscription_charged do
      kind { "subscription.charged" }
      payload do
        {
          event: "subscription.charged",
          data: {
            id: "sub_#{SecureRandom.hex(16)}",
            status: "active",
            current_period_start: Time.current.iso8601,
            current_period_end: 1.month.from_now.iso8601
          }
        }
      end
    end

    trait :pagarme_subscription_canceled do
      kind { "subscription.canceled" }
      payload do
        {
          event: "subscription.canceled",
          data: {
            id: "sub_#{SecureRandom.hex(16)}",
            status: "canceled",
            canceled_at: Time.current.iso8601
          }
        }
      end
    end

    trait :stripe_payment_succeeded do
      kind { "payment_intent.succeeded" }
      payload do
        {
          type: "payment_intent.succeeded",
          data: {
            object: {
              id: "pi_#{SecureRandom.hex(12)}",
              status: "succeeded",
              amount: 10000,
              currency: "brl"
            }
          }
        }
      end
    end

    trait :stripe_payment_failed do
      kind { "payment_intent.payment_failed" }
      payload do
        {
          type: "payment_intent.payment_failed",
          data: {
            object: {
              id: "pi_#{SecureRandom.hex(12)}",
              status: "requires_payment_method",
              last_payment_error: {
                message: "Your card was declined"
              }
            }
          }
        }
      end
    end

    # Processing state traits
    trait :processed do
      processed_at { Time.current }
    end

    trait :unprocessed do
      processed_at { nil }
    end

    # Signature verification traits
    trait :valid_signature do
      signature { "sha256=#{Digest::SHA256.hexdigest(payload.to_json + ENV.fetch('WEBHOOK_SECRET', 'test_secret'))}" }
    end

    trait :invalid_signature do
      signature { "sha256=invalid_signature_#{SecureRandom.hex(16)}" }
    end
  end
end
