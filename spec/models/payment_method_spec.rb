require 'rails_helper'

RSpec.describe PaymentMethod, type: :model do
  describe 'associations' do
    it { should belong_to(:customer) }
  end

  describe 'validations' do
    subject { build(:payment_method) }

    it { should validate_presence_of(:tenant_id) }
    it { should validate_presence_of(:gateway_provider) }

    context 'last4 validation' do
      it 'accepts 4 digits' do
        payment_method = build(:payment_method, last4: '1234')
        expect(payment_method).to be_valid
      end

      it 'rejects less than 4 digits' do
        payment_method = build(:payment_method, last4: '123')
        expect(payment_method).not_to be_valid
        expect(payment_method.errors[:last4]).to be_present
      end

      it 'rejects more than 4 digits' do
        payment_method = build(:payment_method, last4: '12345')
        expect(payment_method).not_to be_valid
        expect(payment_method.errors[:last4]).to be_present
      end

      it 'allows blank last4' do
        payment_method = build(:payment_method, last4: nil)
        expect(payment_method).to be_valid
      end
    end

    context 'exp_month validation' do
      it 'accepts valid months (1-12)' do
        (1..12).each do |month|
          payment_method = build(:payment_method, exp_month: month)
          expect(payment_method).to be_valid
        end
      end

      it 'rejects invalid month 0' do
        payment_method = build(:payment_method, exp_month: 0)
        expect(payment_method).not_to be_valid
      end

      it 'rejects invalid month 13' do
        payment_method = build(:payment_method, exp_month: 13)
        expect(payment_method).not_to be_valid
      end

      it 'allows blank exp_month' do
        payment_method = build(:payment_method, exp_month: nil)
        expect(payment_method).to be_valid
      end
    end

    context 'exp_year validation' do
      it 'accepts current year' do
        payment_method = build(:payment_method, exp_year: Time.current.year)
        expect(payment_method).to be_valid
      end

      it 'accepts future year' do
        payment_method = build(:payment_method, exp_year: Time.current.year + 1)
        expect(payment_method).to be_valid
      end

      it 'rejects past year' do
        payment_method = build(:payment_method, exp_year: Time.current.year - 1)
        expect(payment_method).not_to be_valid
        expect(payment_method.errors[:exp_year]).to be_present
      end

      it 'allows blank exp_year' do
        payment_method = build(:payment_method, exp_year: nil)
        expect(payment_method).to be_valid
      end
    end

    context 'gateway_provider with GatewayProviderValidator' do
      it 'accepts valid gateway providers' do
        %w[pagarme stripe adyen mercadopago].each do |provider|
          payment_method = build(:payment_method, gateway_provider: provider)
          expect(payment_method).to be_valid
        end
      end

      it 'rejects invalid gateway provider' do
        payment_method = build(:payment_method, gateway_provider: 'invalid_gateway')
        expect(payment_method).not_to be_valid
        expect(payment_method.errors[:gateway_provider]).to be_present
      end
    end
  end

  describe 'scopes' do
    let(:customer) { create(:customer) }
    let!(:visa_card) { create(:payment_method, :visa, customer: customer) }
    let!(:mastercard) { create(:payment_method, :mastercard, customer: customer) }
    let!(:default_card) { create(:payment_method, :visa, :default, customer: customer) }
    let!(:expired_card) do
      # Cartão que expirou no mês passado (era válido quando criado)
      # Outubro 2025 -> Setembro 2025 já passou
      create(:payment_method, customer: customer,
             exp_year: 2025,
             exp_month: 9)  # Setembro já passou
    end
    let!(:pagarme_card) { create(:payment_method, :pagarme, customer: customer) }
    let!(:stripe_card) { create(:payment_method, :stripe, customer: customer) }

    describe '.for_customer' do
      it 'returns payment methods for specific customer' do
        expect(PaymentMethod.for_customer(customer)).to include(visa_card, mastercard, default_card)
      end
    end

    describe '.default_for_customer' do
      it 'returns only default payment methods' do
        expect(PaymentMethod.default_for_customer).to include(default_card)
        expect(PaymentMethod.default_for_customer).not_to include(visa_card, mastercard)
      end
    end

    describe '.by_gateway' do
      it 'returns payment methods for specific gateway' do
        expect(PaymentMethod.by_gateway('pagarme')).to include(pagarme_card)
        expect(PaymentMethod.by_gateway('stripe')).to include(stripe_card)
      end
    end

    describe '.active' do
      it 'returns only non-expired payment methods' do
        expect(PaymentMethod.active).to include(visa_card, mastercard, default_card)
        expect(PaymentMethod.active).not_to include(expired_card)
      end
    end

    describe '.expired' do
      it 'returns only expired payment methods' do
        expect(PaymentMethod.expired).to include(expired_card)
        expect(PaymentMethod.expired).not_to include(visa_card, mastercard, default_card)
      end
    end
  end

  describe '#expired?' do
    it 'returns true for expired card' do
      payment_method = build(:payment_method, exp_year: Time.current.year - 1, exp_month: 12)
      expect(payment_method.expired?).to be true
    end

    it 'returns false for valid card' do
      payment_method = build(:payment_method, exp_year: Time.current.year + 1, exp_month: 12)
      expect(payment_method.expired?).to be false
    end

    it 'returns false when exp_year is blank' do
      payment_method = build(:payment_method, exp_year: nil, exp_month: 12)
      expect(payment_method.expired?).to be false
    end

    it 'returns false when exp_month is blank' do
      payment_method = build(:payment_method, exp_year: Time.current.year + 1, exp_month: nil)
      expect(payment_method.expired?).to be false
    end
  end

  describe '#active?' do
    it 'returns true for non-expired card' do
      payment_method = build(:payment_method, exp_year: Time.current.year + 1, exp_month: 12)
      expect(payment_method.active?).to be true
    end

    it 'returns false for expired card' do
      payment_method = build(:payment_method, exp_year: Time.current.year - 1, exp_month: 12)
      expect(payment_method.active?).to be false
    end
  end

  describe '#masked_number' do
    it 'returns masked card number' do
      payment_method = build(:payment_method, last4: '4242')
      expect(payment_method.masked_number).to eq('**** **** **** 4242')
    end

    it 'returns nil when last4 is blank' do
      payment_method = build(:payment_method, last4: nil)
      expect(payment_method.masked_number).to be_nil
    end
  end

  describe '#display_name' do
    it 'returns brand and masked number' do
      payment_method = build(:payment_method, brand: 'visa', last4: '4242')
      expect(payment_method.display_name).to eq('Visa **** **** **** 4242')
    end

    it 'returns only masked number when brand is blank' do
      payment_method = build(:payment_method, brand: nil, last4: '4242')
      expect(payment_method.display_name).to eq('**** **** **** 4242')
    end

    it 'returns only brand when last4 is blank' do
      payment_method = build(:payment_method, brand: 'visa', last4: nil)
      expect(payment_method.display_name).to eq('Visa')
    end

    it 'returns "Payment Method" when both are blank' do
      payment_method = build(:payment_method, brand: nil, last4: nil)
      expect(payment_method.display_name).to eq('Payment Method')
    end
  end

  describe 'Tenantable concern' do
    let(:tenant_id) { 1 }
    let(:payment_method) { create(:payment_method, tenant_id: tenant_id) }

    describe '.for_tenant' do
      it 'returns payment methods for specific tenant' do
        expect(PaymentMethod.for_tenant(tenant_id)).to include(payment_method)
      end
    end

    describe '#belongs_to_tenant?' do
      it 'returns true for same tenant' do
        expect(payment_method.belongs_to_tenant?(tenant_id)).to be true
      end

      it 'returns false for different tenant' do
        expect(payment_method.belongs_to_tenant?(999)).to be false
      end
    end
  end

  describe 'GatewaySyncable concern' do
    describe '#synced_with_gateway?' do
      it 'returns true when gateway_token is present' do
        payment_method = build(:payment_method, gateway_token: 'pm_123abc')
        expect(payment_method.synced_with_gateway?).to be true
      end

      it 'returns false when gateway_token is nil' do
        payment_method = build(:payment_method, gateway_token: nil)
        expect(payment_method.synced_with_gateway?).to be false
      end
    end

    describe '#gateway_id' do
      it 'returns the gateway_token' do
        payment_method = build(:payment_method, gateway_token: 'pm_123abc')
        expect(payment_method.gateway_id).to eq('pm_123abc')
      end
    end

    describe '#gateway_id=' do
      it 'sets the gateway_token' do
        payment_method = build(:payment_method)
        payment_method.gateway_id = 'pm_456def'
        expect(payment_method.gateway_token).to eq('pm_456def')
      end
    end

    describe '#gateway_name' do
      it 'returns gateway name for pagarme' do
        payment_method = build(:payment_method, gateway_provider: 'pagarme')
        expect(payment_method.gateway_name).to be_present
      end

      it 'returns gateway name for stripe' do
        payment_method = build(:payment_method, gateway_provider: 'stripe')
        expect(payment_method.gateway_name).to be_present
      end
    end
  end
end
