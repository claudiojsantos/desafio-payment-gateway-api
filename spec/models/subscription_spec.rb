require 'rails_helper'

RSpec.describe Subscription, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:subscription)).to be_valid
    end
  end

  describe 'associations' do
    it { should belong_to(:customer) }
    it { should belong_to(:plan) }
    it { should belong_to(:product) }
    it { should have_many(:invoices).dependent(:restrict_with_error) }
  end

  describe 'validations' do
    subject { create(:subscription) }

    it { should validate_presence_of(:external_id) }
    it { should validate_presence_of(:status) }
    it { should validate_presence_of(:gateway_provider) }
    it { should validate_presence_of(:current_period_start) }
    it { should validate_presence_of(:current_period_end) }
    it { should validate_uniqueness_of(:external_id).scoped_to(:tenant_id, :product_id) }

    context 'status validation with CategoryValidator' do
      it 'accepts valid statuses' do
        %w[pending active inactive suspended canceled].each do |status|
          subscription = build(:subscription, status: status)
          expect(subscription).to be_valid
        end
      end

      it 'rejects invalid status' do
        subscription = build(:subscription, status: 'invalid_status')
        expect(subscription).not_to be_valid
        expect(subscription.errors[:status]).to include(match(/must be one of/))
      end
    end

    context 'gateway_provider validation with GatewayProviderValidator' do
      it 'accepts valid gateway providers' do
        %w[pagarme stripe adyen mercadopago].each do |provider|
          subscription = build(:subscription, gateway_provider: provider)
          expect(subscription).to be_valid
        end
      end

      it 'rejects invalid gateway provider' do
        subscription = build(:subscription, gateway_provider: 'paypal')
        expect(subscription).not_to be_valid
        expect(subscription.errors[:gateway_provider]).to be_present
      end
    end

    context 'current_period_end_after_start custom validation' do
      it 'rejects when period end is before start' do
        subscription = build(:subscription,
                            current_period_start: Time.current,
                            current_period_end: 1.day.ago)
        expect(subscription).not_to be_valid
        expect(subscription.errors[:current_period_end]).to include("must be after current period start")
      end

      it 'rejects when period end equals start' do
        time = Time.current
        subscription = build(:subscription,
                            current_period_start: time,
                            current_period_end: time)
        expect(subscription).not_to be_valid
        expect(subscription.errors[:current_period_end]).to include("must be after current period start")
      end

      it 'accepts when period end is after start' do
        subscription = build(:subscription,
                            current_period_start: Time.current,
                            current_period_end: 30.days.from_now)
        expect(subscription).to be_valid
      end
    end
  end

  describe 'concerns' do
    describe 'Tenantable' do
      let(:subscription1) { create(:subscription, tenant_id: 1) }
      let(:subscription2) { create(:subscription, tenant_id: 2) }

      it 'filters by tenant' do
        results = Subscription.for_tenant(1)
        expect(results).to include(subscription1)
        expect(results).not_to include(subscription2)
      end

      it 'checks if belongs to tenant' do
        expect(subscription1.belongs_to_tenant?(1)).to be true
        expect(subscription1.belongs_to_tenant?(2)).to be false
      end
    end

    describe 'GatewaySyncable' do
      let(:synced_subscription) { create(:subscription, :pagarme) }
      let(:unsynced_subscription) { create(:subscription) }

      it 'checks if synced with gateway' do
        expect(synced_subscription.synced_with_gateway?).to be true
        expect(unsynced_subscription.synced_with_gateway?).to be false
      end

      it 'returns gateway ID' do
        expect(synced_subscription.gateway_id).to be_present
        expect(unsynced_subscription.gateway_id).to be_nil
      end

      it 'returns gateway name' do
        pagarme_sub = create(:subscription, :pagarme)
        stripe_sub = create(:subscription, :stripe)

        expect(pagarme_sub.gateway_name).to eq("Pagar.me")
        expect(stripe_sub.gateway_name).to eq("Stripe")
      end
    end

    describe 'MetadataStorage' do
      let(:subscription) { create(:subscription) }

      it 'sets metadata key' do
        subscription.set_metadata(:trial_days, 14)
        expect(subscription.get_metadata(:trial_days)).to eq(14)
      end

      it 'merges multiple metadata keys' do
        subscription.merge_metadata(key1: "value1", key2: "value2")
        expect(subscription.get_metadata(:key1)).to eq("value1")
        expect(subscription.get_metadata(:key2)).to eq("value2")
      end

      it 'checks if metadata key exists' do
        subscription.set_metadata!(:trial_enabled, true)
        expect(subscription.metadata_key?(:trial_enabled)).to be true
        expect(subscription.metadata_key?(:nonexistent)).to be false
      end
    end
  end

  describe 'scopes' do
    let(:customer) { create(:customer) }
    let(:plan) { create(:plan) }
    let(:product) { create(:product) }

    describe '.for_customer' do
      it 'filters by customer' do
        subscription = create(:subscription, customer: customer)
        other_subscription = create(:subscription)

        results = Subscription.for_customer(customer)
        expect(results).to include(subscription)
        expect(results).not_to include(other_subscription)
      end
    end

    describe '.for_plan' do
      it 'filters by plan' do
        subscription = create(:subscription, plan: plan)
        other_subscription = create(:subscription)

        results = Subscription.for_plan(plan)
        expect(results).to include(subscription)
        expect(results).not_to include(other_subscription)
      end
    end

    describe '.for_product' do
      it 'filters by product' do
        pms_product = create(:product, :pms)
        res_product = create(:product, :res)

        subscription = create(:subscription, product: pms_product)
        other_subscription = create(:subscription, product: res_product)

        results = Subscription.for_product(pms_product)
        expect(results).to include(subscription)
        expect(results).not_to include(other_subscription)
      end
    end

    describe 'status scopes' do
      let!(:active_subscription) { create(:subscription, :active) }
      let!(:inactive_subscription) { create(:subscription, :inactive) }
      let!(:suspended_subscription) { create(:subscription, :suspended) }
      let!(:canceled_subscription) { create(:subscription, :canceled) }

      it '.active returns only active subscriptions' do
        expect(Subscription.active).to include(active_subscription)
        expect(Subscription.active).not_to include(inactive_subscription, suspended_subscription, canceled_subscription)
      end

      it '.inactive returns only inactive subscriptions' do
        expect(Subscription.inactive).to include(inactive_subscription)
        expect(Subscription.inactive).not_to include(active_subscription, suspended_subscription, canceled_subscription)
      end

      it '.suspended returns only suspended subscriptions' do
        expect(Subscription.suspended).to include(suspended_subscription)
        expect(Subscription.suspended).not_to include(active_subscription, inactive_subscription, canceled_subscription)
      end

      it '.canceled returns only canceled subscriptions' do
        expect(Subscription.canceled).to include(canceled_subscription)
        expect(Subscription.canceled).not_to include(active_subscription, inactive_subscription, suspended_subscription)
      end
    end

    describe '.by_gateway' do
      let!(:pagarme_subscription) { create(:subscription, :pagarme) }
      let!(:stripe_subscription) { create(:subscription, :stripe) }

      it 'filters by gateway provider' do
        results = Subscription.by_gateway("pagarme")
        expect(results).to include(pagarme_subscription)
        expect(results).not_to include(stripe_subscription)
      end
    end

    describe '.in_current_period' do
      it 'returns subscriptions in current period' do
        current = create(:subscription,
                        current_period_start: 10.days.ago,
                        current_period_end: 20.days.from_now)
        expired = create(:subscription, :period_expired)

        results = Subscription.in_current_period
        expect(results).to include(current)
        expect(results).not_to include(expired)
      end
    end

    describe '.period_ending_soon' do
      it 'returns subscriptions ending within 7 days' do
        ending_soon = create(:subscription, :period_ending_soon)
        far_future = create(:subscription,
                           current_period_start: Time.current,
                           current_period_end: 30.days.from_now)

        results = Subscription.period_ending_soon
        expect(results).to include(ending_soon)
        expect(results).not_to include(far_future)
      end
    end
  end

  describe 'instance methods' do
    describe 'status check methods' do
      it '#active? returns true for active status' do
        subscription = build(:subscription, :active)
        expect(subscription.active?).to be true
      end

      it '#inactive? returns true for inactive status' do
        subscription = build(:subscription, :inactive)
        expect(subscription.inactive?).to be true
      end

      it '#suspended? returns true for suspended status' do
        subscription = build(:subscription, :suspended)
        expect(subscription.suspended?).to be true
      end

      it '#canceled? returns true for canceled status' do
        subscription = build(:subscription, :canceled)
        expect(subscription.canceled?).to be true
      end
    end

    describe '#in_current_period?' do
      it 'returns true when current time is within period' do
        subscription = build(:subscription,
                            current_period_start: 5.days.ago,
                            current_period_end: 25.days.from_now)
        expect(subscription.in_current_period?).to be true
      end

      it 'returns false when period has expired' do
        subscription = build(:subscription, :period_expired)
        expect(subscription.in_current_period?).to be false
      end

      it 'returns false when period has not started yet' do
        subscription = build(:subscription,
                            current_period_start: 5.days.from_now,
                            current_period_end: 35.days.from_now)
        expect(subscription.in_current_period?).to be false
      end
    end

    describe '#period_ending_soon?' do
      it 'returns true when period ends within 7 days' do
        subscription = build(:subscription,
                            current_period_start: 20.days.ago,
                            current_period_end: 3.days.from_now)
        expect(subscription.period_ending_soon?).to be true
      end

      it 'returns false when period ends beyond 7 days' do
        subscription = build(:subscription,
                            current_period_start: Time.current,
                            current_period_end: 30.days.from_now)
        expect(subscription.period_ending_soon?).to be false
      end

      it 'returns false when period has already ended' do
        subscription = build(:subscription, :period_expired)
        expect(subscription.period_ending_soon?).to be false
      end
    end

    describe '#days_until_renewal' do
      it 'returns number of days until period ends' do
        subscription = build(:subscription,
                            current_period_start: Date.today,
                            current_period_end: Date.today + 5)
        expect(subscription.days_until_renewal).to eq(5)
      end

      it 'returns 0 when period has ended' do
        subscription = build(:subscription, :period_expired)
        expect(subscription.days_until_renewal).to eq(0)
      end

      it 'returns nil when current_period_end is nil' do
        subscription = build(:subscription)
        subscription.current_period_end = nil
        expect(subscription.days_until_renewal).to be_nil
      end
    end
  end
end
