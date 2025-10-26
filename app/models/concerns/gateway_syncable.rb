# frozen_string_literal: true

# GatewaySyncable concern - provides gateway synchronization behavior
# This concern adds methods to check and manage gateway synchronization status
#
# Usage:
#   class Customer < ApplicationRecord
#     include GatewaySyncable
#
#     gateway_id_field :gateway_customer_id
#   end
#
#   customer.synced_with_gateway?
#   customer.gateway_id
#   customer.pagarme?
module GatewaySyncable
  extend ActiveSupport::Concern

  SUPPORTED_GATEWAYS = %w[pagarme stripe adyen mercadopago].freeze

  included do
    class_attribute :gateway_id_attribute, default: :gateway_customer_id

    scope :by_gateway, ->(provider) { where(gateway_provider: provider) }
    scope :synced, -> { where.not(gateway_id_attribute => nil) }
    scope :unsynced, -> { where(gateway_id_attribute => nil) }

    SUPPORTED_GATEWAYS.each do |gateway|
      scope :"#{gateway}_gateway", -> { where(gateway_provider: gateway) }
    end
  end

  class_methods do
    def gateway_id_field(field_name)
      self.gateway_id_attribute = field_name
    end
  end

  def synced_with_gateway?
    send(self.class.gateway_id_attribute).present?
  end

  def gateway_id
    send(self.class.gateway_id_attribute)
  end

  def gateway_id=(id)
    send("#{self.class.gateway_id_attribute}=", id)
  end

  SUPPORTED_GATEWAYS.each do |gateway|
    define_method "#{gateway}?" do
      gateway_provider == gateway
    end
  end

  def gateway_name
    case gateway_provider
    when "pagarme" then "Pagar.me"
    when "stripe" then "Stripe"
    when "adyen" then "Adyen"
    when "mercadopago" then "MercadoPago"
    else gateway_provider&.titleize
    end
  end

  def supported_gateway?
    SUPPORTED_GATEWAYS.include?(gateway_provider)
  end
end
