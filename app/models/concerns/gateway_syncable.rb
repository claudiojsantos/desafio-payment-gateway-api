# frozen_string_literal: true

# GatewaySyncable concern
#
# Provides gateway synchronization behavior for models that integrate with payment gateways.
#
# Usage:
#   class Customer < ApplicationRecord
#     include GatewaySyncable
#
#     gateway_id_field :gateway_customer_id
#   end
#
#   customer.synced_with_gateway?  # => true/false
#   customer.gateway_id            # => "cus_123abc"
#   customer.gateway_name          # => "Pagar.me"
#
module GatewaySyncable
  extend ActiveSupport::Concern

  included do
    class_attribute :gateway_id_attribute, default: :gateway_customer_id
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

  def gateway_name
    GatewayConfiguration.gateway_name(gateway_provider) || gateway_provider&.titleize
  end
end
