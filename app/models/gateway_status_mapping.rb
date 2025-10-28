class GatewayStatusMapping < ApplicationRecord
  SUPPORTED_GATEWAYS = %w[pagarme stripe adyen mercadopago].freeze
  SUPPORTED_ENTITIES = %w[Payment Subscription Invoice Transaction].freeze

  validates :gateway_provider, presence: true, inclusion: { in: SUPPORTED_GATEWAYS }
  validates :entity_type, presence: true, inclusion: { in: SUPPORTED_ENTITIES }
  validates :gateway_status, presence: true
  validates :canonical_status, presence: true
  validates :gateway_status, uniqueness: { scope: [ :gateway_provider, :entity_type ] }

  scope :for_gateway, ->(provider) { where(gateway_provider: provider) }
  scope :for_entity, ->(entity) { where(entity_type: entity) }
  scope :for_payments, -> { where(entity_type: "Payment") }
  scope :for_subscriptions, -> { where(entity_type: "Subscription") }
  scope :for_invoices, -> { where(entity_type: "Invoice") }
  scope :for_transactions, -> { where(entity_type: "Transaction") }

  def self.translate_to_canonical(gateway_provider:, entity_type:, gateway_status:)
    mapping = find_by(
      gateway_provider: gateway_provider,
      entity_type: entity_type,
      gateway_status: gateway_status
    )

    return mapping.canonical_status if mapping

    Rails.logger.warn(
      "No mapping found for gateway=#{gateway_provider}, " \
      "entity=#{entity_type}, status=#{gateway_status}"
    )

    gateway_status
  end

  def self.translate_to_gateway(gateway_provider:, entity_type:, canonical_status:)
    mapping = find_by(
      gateway_provider: gateway_provider,
      entity_type: entity_type,
      canonical_status: canonical_status
    )

    return mapping.gateway_status if mapping

    Rails.logger.warn(
      "No reverse mapping found for gateway=#{gateway_provider}, " \
      "entity=#{entity_type}, canonical_status=#{canonical_status}"
    )

    canonical_status
  end

  def self.mappings_for(gateway_provider:, entity_type:)
    for_gateway(gateway_provider).for_entity(entity_type)
  end

  def to_s
    "#{gateway_provider}/#{entity_type}: #{gateway_status} → #{canonical_status}"
  end
end
