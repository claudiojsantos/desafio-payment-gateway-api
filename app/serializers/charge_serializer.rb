# frozen_string_literal: true

class ChargeSerializer
  attr_reader :charge

  def initialize(charge)
    @charge = charge
  end

  def as_json(_options = {})
    {
      id: charge.id,
      external_id: charge.external_id,
      customer_id: charge.customer_id,
      payment_method_id: charge.payment_method_id,
      charge_type_id: charge.charge_type_id,
      amount_cents: charge.amount_cents,
      currency: charge.currency,
      status: charge.status,
      gateway_provider: charge.gateway_provider,
      gateway_charge_id: charge.gateway_charge_id,
      metadata: charge.metadata,
      created_at: charge.created_at&.iso8601,
      updated_at: charge.updated_at&.iso8601
    }
  end

  def self.collection(charges)
    charges.map { |charge| new(charge).as_json }
  end
end
