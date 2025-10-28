require 'rails_helper'

RSpec.describe WebhookEvent, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(create(:webhook_event)).to be_valid
    end
  end

  describe 'validations' do
    subject { create(:webhook_event) }

    it { should validate_presence_of(:kind) }
    it { should validate_presence_of(:idempotency_key) }
    it { should validate_presence_of(:payload) }
    it { should validate_presence_of(:signature) }

    context 'idempotency_key uniqueness' do
      let(:product) { create(:product, :pms) }
      let!(:existing_event) do
        create(:webhook_event, tenant_id: 1, product: product, idempotency_key: 'unique_key_123')
      end

      it 'allows same idempotency_key for different tenant' do
        duplicate = build(:webhook_event,
          tenant_id: 2,
          product: product,
          idempotency_key: 'unique_key_123')
        expect(duplicate).to be_valid
      end

      it 'allows same idempotency_key for different product' do
        other_product = create(:product, :res)
        duplicate = build(:webhook_event,
          tenant_id: 1,
          product: other_product,
          idempotency_key: 'unique_key_123')
        expect(duplicate).to be_valid
      end

      it 'rejects duplicate idempotency_key for same tenant and product' do
        duplicate = build(:webhook_event,
          tenant_id: 1,
          product: product,
          idempotency_key: 'unique_key_123')
        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:idempotency_key]).to include('has already been taken')
      end
    end
  end

  describe 'associations' do
    it { should belong_to(:product) }
  end

  describe 'concerns' do
    describe 'Tenantable' do
      it 'includes Tenantable concern' do
        expect(WebhookEvent.ancestors).to include(Tenantable)
      end

      it 'validates presence of tenant_id' do
        expect(build(:webhook_event, tenant_id: nil)).not_to be_valid
      end

      it 'provides .for_tenant scope' do
        tenant1_event = create(:webhook_event, tenant_id: 1)
        tenant2_event = create(:webhook_event, tenant_id: 2)

        results = WebhookEvent.for_tenant(1)
        expect(results).to include(tenant1_event)
        expect(results).not_to include(tenant2_event)
      end
    end
  end

  describe 'scopes' do
    let(:product_pms) { create(:product, :pms) }
    let(:product_res) { create(:product, :res) }
    let!(:pms_event) { create(:webhook_event, product: product_pms, kind: 'charge.paid') }
    let!(:res_event) { create(:webhook_event, product: product_res, kind: 'subscription.created') }
    let!(:processed_event) { create(:webhook_event, :processed, kind: 'charge.refunded') }
    let!(:unprocessed_event) { create(:webhook_event, :unprocessed, kind: 'charge.paid') }

    describe '.for_product' do
      it 'returns events for specific product' do
        results = WebhookEvent.for_product(product_pms)
        expect(results).to include(pms_event)
        expect(results).not_to include(res_event)
      end
    end

    describe '.by_kind' do
      it 'returns events of specific kind' do
        results = WebhookEvent.by_kind('charge.paid')
        expect(results).to include(pms_event, unprocessed_event)
        expect(results).not_to include(res_event, processed_event)
      end
    end

    describe '.processed' do
      it 'returns only processed events' do
        results = WebhookEvent.processed
        expect(results).to include(processed_event)
        expect(results).not_to include(pms_event, res_event, unprocessed_event)
      end
    end

    describe '.unprocessed' do
      it 'returns only unprocessed events' do
        results = WebhookEvent.unprocessed
        expect(results).to include(pms_event, res_event, unprocessed_event)
        expect(results).not_to include(processed_event)
      end
    end

    describe '.recent' do
      it 'returns events ordered by created_at descending' do
        older_event = create(:webhook_event, created_at: 2.days.ago)
        newer_event = create(:webhook_event, created_at: 1.day.ago)

        results = WebhookEvent.recent.where(id: [ older_event.id, newer_event.id ])
        expect(results.first).to eq(newer_event)
        expect(results.second).to eq(older_event)
      end
    end
  end

  describe 'instance methods' do
    describe '#processed?' do
      it 'returns true when processed_at is present' do
        event = create(:webhook_event, :processed)
        expect(event.processed?).to be true
      end

      it 'returns false when processed_at is nil' do
        event = create(:webhook_event, :unprocessed)
        expect(event.processed?).to be false
      end
    end

    describe '#unprocessed?' do
      it 'returns true when processed_at is nil' do
        event = create(:webhook_event, :unprocessed)
        expect(event.unprocessed?).to be true
      end

      it 'returns false when processed_at is present' do
        event = create(:webhook_event, :processed)
        expect(event.unprocessed?).to be false
      end
    end

    describe '#mark_as_processed!' do
      it 'sets processed_at to current time' do
        event = create(:webhook_event, :unprocessed)
        expect(event.processed_at).to be_nil

        event.mark_as_processed!
        expect(event.reload.processed_at).to be_within(1.second).of(Time.current)
      end

      it 'persists the change to database' do
        event = create(:webhook_event, :unprocessed)
        event.mark_as_processed!

        reloaded = WebhookEvent.find(event.id)
        expect(reloaded.processed_at).to be_present
      end
    end

    describe '#event_data' do
      it 'returns payload with symbolized keys' do
        event = create(:webhook_event, :pagarme_charge_paid)
        data = event.event_data

        expect(data).to be_a(Hash)
        expect(data.keys).to all(be_a(Symbol))
        expect(data[:event]).to eq('charge.paid')
        expect(data[:data]).to be_a(Hash)
        expect(data[:data][:status]).to eq('paid')
      end

      it 'handles nested hashes' do
        event = create(:webhook_event, :pagarme_charge_paid)
        data = event.event_data

        expect(data[:data][:customer]).to be_a(Hash)
        expect(data[:data][:customer][:id]).to be_present
      end

      it 'returns nil when payload is nil' do
        event = build(:webhook_event, payload: nil)
        expect(event.event_data).to be_nil
      end
    end
  end

  describe 'payload structure' do
    context 'Pagar.me webhook events' do
      it 'stores charge.paid payload correctly' do
        event = create(:webhook_event, :pagarme_charge_paid)
        expect(event.payload['event']).to eq('charge.paid')
        expect(event.payload['data']['status']).to eq('paid')
        expect(event.payload['data']['amount']).to eq(10000)
      end

      it 'stores subscription.created payload correctly' do
        event = create(:webhook_event, :pagarme_subscription_created)
        expect(event.payload['event']).to eq('subscription.created')
        expect(event.payload['data']['status']).to eq('active')
      end
    end

    context 'Stripe webhook events' do
      it 'stores payment_intent.succeeded payload correctly' do
        event = create(:webhook_event, :stripe_payment_succeeded)
        expect(event.payload['type']).to eq('payment_intent.succeeded')
        expect(event.payload['data']['object']['status']).to eq('succeeded')
      end

      it 'stores payment_intent.payment_failed payload correctly' do
        event = create(:webhook_event, :stripe_payment_failed)
        expect(event.payload['type']).to eq('payment_intent.payment_failed')
        expect(event.payload['data']['object']['last_payment_error']).to be_present
      end
    end
  end
end
