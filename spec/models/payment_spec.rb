require 'rails_helper'

RSpec.describe Payment, type: :model do
  describe 'associations' do
    it { should belong_to(:customer) }
    it { should belong_to(:payment_method) }
    it { should belong_to(:product) }
    it { should belong_to(:charge_type).optional }
  end

  describe 'validations' do
    subject { build(:payment) }

    it { should validate_presence_of(:tenant_id) }
    it { should validate_presence_of(:external_id) }
    it { should validate_presence_of(:amount_cents) }
    it { should validate_presence_of(:currency) }
    it { should validate_presence_of(:status) }
    it { should validate_presence_of(:gateway_provider) }

    it { should validate_uniqueness_of(:external_id).scoped_to(:tenant_id, :product_id) }
    it { should validate_inclusion_of(:currency).in_array(%w[BRL USD EUR]) }
    it { should validate_inclusion_of(:status).in_array(%w[created processing authorized paid failed refunded canceled]) }

    context 'amount_cents with MoneyValidator' do
      it 'accepts valid amounts' do
        payment = build(:payment, amount_cents: 100)
        expect(payment).to be_valid
      end

      it 'rejects amounts below minimum' do
        payment = build(:payment, amount_cents: 50)
        expect(payment).not_to be_valid
        expect(payment.errors[:amount_cents]).to be_present
      end

      it 'rejects zero' do
        payment = build(:payment, amount_cents: 0)
        expect(payment).not_to be_valid
      end

      it 'rejects negative values' do
        payment = build(:payment, amount_cents: -100)
        expect(payment).not_to be_valid
      end
    end

    context 'gateway_provider with GatewayProviderValidator' do
      it 'accepts valid gateway providers' do
        %w[pagarme stripe adyen mercadopago].each do |provider|
          payment = build(:payment, gateway_provider: provider)
          expect(payment).to be_valid
        end
      end

      it 'rejects invalid gateway provider' do
        payment = build(:payment, gateway_provider: 'invalid_gateway')
        expect(payment).not_to be_valid
        expect(payment.errors[:gateway_provider]).to be_present
      end
    end
  end

  describe 'scopes' do
    let(:customer) { create(:customer) }
    let(:payment_method) { create(:payment_method, customer: customer) }
    let(:product) { create(:product) }

    let!(:one_time_payment) do
      create(:payment, customer: customer, payment_method: payment_method, product: product,
                       charge_type: create(:charge_type, :one_time))
    end

    let!(:recurring_payment) do
      create(:payment, customer: customer, payment_method: payment_method, product: product,
                       charge_type: create(:charge_type, :subscription_recurring))
    end

    let!(:installment_payment) do
      create(:payment, customer: customer, payment_method: payment_method, product: product,
                       charge_type: create(:charge_type, :installment))
    end

    let!(:payment_without_charge_type) do
      create(:payment, customer: customer, payment_method: payment_method, product: product,
                       charge_type: nil)
    end

    describe '.one_time' do
      it 'returns only one-time payments' do
        expect(Payment.one_time).to include(one_time_payment)
        expect(Payment.one_time).not_to include(recurring_payment, installment_payment)
      end
    end

    describe '.recurring' do
      it 'returns only recurring payments' do
        expect(Payment.recurring).to include(recurring_payment)
        expect(Payment.recurring).not_to include(one_time_payment, installment_payment)
      end
    end

    describe '.installment' do
      it 'returns only installment payments' do
        expect(Payment.installment).to include(installment_payment)
        expect(Payment.installment).not_to include(one_time_payment, recurring_payment)
      end
    end

    describe '.with_charge_type' do
      it 'returns payments with charge type' do
        expect(Payment.with_charge_type).to include(one_time_payment, recurring_payment, installment_payment)
        expect(Payment.with_charge_type).not_to include(payment_without_charge_type)
      end
    end

    describe '.without_charge_type' do
      it 'returns payments without charge type' do
        expect(Payment.without_charge_type).to include(payment_without_charge_type)
        expect(Payment.without_charge_type).not_to include(one_time_payment, recurring_payment, installment_payment)
      end
    end
  end

  describe 'delegations' do
    context 'with charge_type' do
      let(:charge_type) { create(:charge_type, :one_time) }
      let(:payment) { build(:payment, charge_type: charge_type) }

      it 'delegates one_time? to charge_type' do
        expect(payment.one_time?).to eq(charge_type.one_time?)
      end

      it 'delegates recurring? to charge_type' do
        expect(payment.recurring?).to eq(charge_type.recurring?)
      end

      it 'delegates installment? to charge_type' do
        expect(payment.installment?).to eq(charge_type.installment?)
      end

      it 'delegates requires_subscription? to charge_type' do
        expect(payment.requires_subscription?).to eq(charge_type.requires_subscription?)
      end
    end

    context 'without charge_type' do
      let(:payment) { build(:payment, charge_type: nil) }

      it 'returns nil for one_time?' do
        expect(payment.one_time?).to be_nil
      end

      it 'returns nil for recurring?' do
        expect(payment.recurring?).to be_nil
      end

      it 'returns nil for installment?' do
        expect(payment.installment?).to be_nil
      end

      it 'returns nil for requires_subscription?' do
        expect(payment.requires_subscription?).to be_nil
      end
    end
  end

  describe '#charge_type_name' do
    context 'with charge_type' do
      let(:charge_type) { create(:charge_type, :one_time, name: 'One-time Payment') }
      let(:payment) { build(:payment, charge_type: charge_type) }

      it 'returns the charge type name' do
        expect(payment.charge_type_name).to eq('One-time Payment')
      end
    end

    context 'without charge_type' do
      let(:payment) { build(:payment, charge_type: nil) }

      it 'returns "Unknown"' do
        expect(payment.charge_type_name).to eq('Unknown')
      end
    end
  end

  describe '#charge_type_category' do
    context 'with charge_type' do
      let(:charge_type) { create(:charge_type, :one_time) }
      let(:payment) { build(:payment, charge_type: charge_type) }

      it 'returns the charge type category' do
        expect(payment.charge_type_category).to eq(charge_type.category)
      end
    end

    context 'without charge_type' do
      let(:payment) { build(:payment, charge_type: nil) }

      it 'returns nil' do
        expect(payment.charge_type_category).to be_nil
      end
    end
  end

  describe 'Tenantable concern' do
    let(:tenant_id) { 1 }
    let(:payment) { create(:payment, tenant_id: tenant_id) }

    describe '.for_tenant' do
      it 'returns payments for specific tenant' do
        expect(Payment.for_tenant(tenant_id)).to include(payment)
      end
    end

    describe '#belongs_to_tenant?' do
      it 'returns true for same tenant' do
        expect(payment.belongs_to_tenant?(tenant_id)).to be true
      end

      it 'returns false for different tenant' do
        expect(payment.belongs_to_tenant?(999)).to be false
      end
    end
  end

  describe 'MetadataStorage concern' do
    let(:payment) { create(:payment) }

    describe '#set_metadata' do
      it 'sets metadata value' do
        payment.set_metadata(:key, 'value')
        expect(payment.get_metadata(:key)).to eq('value')
      end
    end

    describe '#merge_metadata' do
      it 'merges metadata' do
        payment.merge_metadata(key1: 'value1', key2: 'value2')
        expect(payment.get_metadata(:key1)).to eq('value1')
        expect(payment.get_metadata(:key2)).to eq('value2')
      end
    end

    describe '#delete_metadata' do
      it 'deletes metadata key' do
        payment.set_metadata(:key, 'value')
        payment.delete_metadata(:key)
        expect(payment.get_metadata(:key)).to be_nil
      end
    end
  end

  describe 'GatewaySyncable concern' do
    describe '#synced_with_gateway?' do
      it 'returns true when gateway_charge_id is present' do
        payment = build(:payment, gateway_charge_id: 'ch_123abc')
        expect(payment.synced_with_gateway?).to be true
      end

      it 'returns false when gateway_charge_id is nil' do
        payment = build(:payment, gateway_charge_id: nil)
        expect(payment.synced_with_gateway?).to be false
      end
    end

    describe '#gateway_id' do
      it 'returns the gateway_charge_id' do
        payment = build(:payment, gateway_charge_id: 'ch_123abc')
        expect(payment.gateway_id).to eq('ch_123abc')
      end
    end

    describe '#gateway_id=' do
      it 'sets the gateway_charge_id' do
        payment = build(:payment)
        payment.gateway_id = 'ch_456def'
        expect(payment.gateway_charge_id).to eq('ch_456def')
      end
    end

    describe '#gateway_name' do
      it 'returns gateway name for pagarme' do
        payment = build(:payment, gateway_provider: 'pagarme')
        expect(payment.gateway_name).to be_present
      end

      it 'returns gateway name for stripe' do
        payment = build(:payment, gateway_provider: 'stripe')
        expect(payment.gateway_name).to be_present
      end
    end
  end
end
