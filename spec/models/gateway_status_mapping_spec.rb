require 'rails_helper'

RSpec.describe GatewayStatusMapping, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(create(:gateway_status_mapping)).to be_valid
    end
  end

  describe 'validations' do
    subject { create(:gateway_status_mapping) }

    it { should validate_presence_of(:gateway_provider) }
    it { should validate_presence_of(:entity_type) }
    it { should validate_presence_of(:gateway_status) }
    it { should validate_presence_of(:canonical_status) }
    it { should validate_inclusion_of(:gateway_provider).in_array(%w[pagarme stripe adyen mercadopago]) }
    it { should validate_inclusion_of(:entity_type).in_array(%w[Payment Subscription Invoice Transaction]) }

    describe 'gateway_status uniqueness' do
      let!(:existing_mapping) do
        create(:gateway_status_mapping,
          gateway_provider: 'pagarme',
          entity_type: 'Payment',
          gateway_status: 'paid')
      end

      it 'allows same gateway_status for different gateway_provider' do
        duplicate = build(:gateway_status_mapping,
          gateway_provider: 'stripe',
          entity_type: 'Payment',
          gateway_status: 'paid')
        expect(duplicate).to be_valid
      end

      it 'allows same gateway_status for different entity_type' do
        duplicate = build(:gateway_status_mapping,
          gateway_provider: 'pagarme',
          entity_type: 'Subscription',
          gateway_status: 'paid')
        expect(duplicate).to be_valid
      end

      it 'rejects duplicate gateway_status for same gateway_provider and entity_type' do
        duplicate = build(:gateway_status_mapping,
          gateway_provider: 'pagarme',
          entity_type: 'Payment',
          gateway_status: 'paid')
        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:gateway_status]).to include('has already been taken')
      end
    end
  end

  describe 'scopes' do
    let!(:pagarme_payment) { create(:gateway_status_mapping, gateway_provider: 'pagarme', entity_type: 'Payment') }
    let!(:stripe_payment) { create(:gateway_status_mapping, gateway_provider: 'stripe', entity_type: 'Payment') }
    let!(:pagarme_subscription) { create(:gateway_status_mapping, gateway_provider: 'pagarme', entity_type: 'Subscription') }

    it 'filters by gateway' do
      expect(GatewayStatusMapping.for_gateway('pagarme')).to include(pagarme_payment, pagarme_subscription)
      expect(GatewayStatusMapping.for_gateway('pagarme')).not_to include(stripe_payment)
    end

    it 'filters by entity' do
      expect(GatewayStatusMapping.for_payments).to include(pagarme_payment, stripe_payment)
      expect(GatewayStatusMapping.for_payments).not_to include(pagarme_subscription)
    end
  end

  describe '.translate_to_canonical' do
    let!(:mapping) do
      create(:gateway_status_mapping,
        gateway_provider: 'pagarme',
        entity_type: 'Payment',
        gateway_status: 'paid',
        canonical_status: 'paid'
      )
    end

    it 'translates gateway status to canonical status' do
      result = GatewayStatusMapping.translate_to_canonical(
        gateway_provider: 'pagarme',
        entity_type: 'Payment',
        gateway_status: 'paid'
      )

      expect(result).to eq('paid')
    end

    it 'returns gateway status as fallback when no mapping found' do
      result = GatewayStatusMapping.translate_to_canonical(
        gateway_provider: 'pagarme',
        entity_type: 'Payment',
        gateway_status: 'unknown_status'
      )

      expect(result).to eq('unknown_status')
    end
  end

  describe '.translate_to_gateway' do
    let!(:mapping) do
      create(:gateway_status_mapping,
        gateway_provider: 'stripe',
        entity_type: 'Payment',
        gateway_status: 'succeeded',
        canonical_status: 'paid'
      )
    end

    it 'translates canonical status to gateway status' do
      result = GatewayStatusMapping.translate_to_gateway(
        gateway_provider: 'stripe',
        entity_type: 'Payment',
        canonical_status: 'paid'
      )

      expect(result).to eq('succeeded')
    end

    it 'returns canonical status as fallback when no mapping found' do
      result = GatewayStatusMapping.translate_to_gateway(
        gateway_provider: 'stripe',
        entity_type: 'Payment',
        canonical_status: 'unknown'
      )

      expect(result).to eq('unknown')
    end
  end

  describe '.mappings_for' do
    let!(:pagarme_payment_1) do
      create(:gateway_status_mapping,
        gateway_provider: 'pagarme',
        entity_type: 'Payment',
        gateway_status: 'paid',
        canonical_status: 'paid')
    end

    let!(:pagarme_payment_2) do
      create(:gateway_status_mapping,
        gateway_provider: 'pagarme',
        entity_type: 'Payment',
        gateway_status: 'authorized',
        canonical_status: 'authorized')
    end

    let!(:stripe_payment) do
      create(:gateway_status_mapping,
        gateway_provider: 'stripe',
        entity_type: 'Payment',
        gateway_status: 'succeeded',
        canonical_status: 'paid')
    end

    it 'returns all mappings for specific gateway and entity' do
      results = GatewayStatusMapping.mappings_for(
        gateway_provider: 'pagarme',
        entity_type: 'Payment'
      )

      expect(results).to include(pagarme_payment_1, pagarme_payment_2)
      expect(results).not_to include(stripe_payment)
    end
  end

  describe '#to_s' do
    it 'returns a readable representation' do
      mapping = build(:gateway_status_mapping,
        gateway_provider: 'pagarme',
        entity_type: 'Payment',
        gateway_status: 'paid',
        canonical_status: 'paid'
      )

      expect(mapping.to_s).to eq('pagarme/Payment: paid → paid')
    end

    it 'shows different gateway and canonical statuses' do
      mapping = build(:gateway_status_mapping,
        gateway_provider: 'stripe',
        entity_type: 'Payment',
        gateway_status: 'succeeded',
        canonical_status: 'paid'
      )

      expect(mapping.to_s).to eq('stripe/Payment: succeeded → paid')
    end
  end

  describe 'multi-gateway status mapping' do
    it 'maps Stripe "succeeded" to canonical "paid"' do
      create(:gateway_status_mapping, :stripe_payment, :succeeded_mapping)

      result = GatewayStatusMapping.translate_to_canonical(
        gateway_provider: 'stripe',
        entity_type: 'Payment',
        gateway_status: 'succeeded'
      )

      expect(result).to eq('paid')
    end

    it 'maps Pagar.me "paid" to canonical "paid"' do
      create(:gateway_status_mapping, :pagarme_payment, :paid_mapping)

      result = GatewayStatusMapping.translate_to_canonical(
        gateway_provider: 'pagarme',
        entity_type: 'Payment',
        gateway_status: 'paid'
      )

      expect(result).to eq('paid')
    end

    it 'reverse maps canonical "paid" to Stripe "succeeded"' do
      create(:gateway_status_mapping, :stripe_payment, :succeeded_mapping)

      result = GatewayStatusMapping.translate_to_gateway(
        gateway_provider: 'stripe',
        entity_type: 'Payment',
        canonical_status: 'paid'
      )

      expect(result).to eq('succeeded')
    end
  end

  describe 'constants' do
    it 'defines SUPPORTED_GATEWAYS' do
      expect(GatewayStatusMapping::SUPPORTED_GATEWAYS).to eq(%w[pagarme stripe adyen mercadopago])
    end

    it 'defines SUPPORTED_ENTITIES' do
      expect(GatewayStatusMapping::SUPPORTED_ENTITIES).to eq(%w[Payment Subscription Invoice Transaction])
    end
  end
end
