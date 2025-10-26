# frozen_string_literal: true

# GatewayConfiguration - Single source of truth for payment gateway configuration
# This module centralizes all gateway-related configuration to avoid duplication
# between validators and concerns.
#
# Usage:
#   GatewayConfiguration::SUPPORTED_GATEWAYS
#   GatewayConfiguration.supported?("pagarme")
#   GatewayConfiguration.gateway_name("pagarme")
module GatewayConfiguration
  SUPPORTED_GATEWAYS = %w[
    pagarme
    stripe
    adyen
    mercadopago
  ].freeze

  GATEWAY_NAMES = {
    "pagarme" => "Pagar.me",
    "stripe" => "Stripe",
    "adyen" => "Adyen",
    "mercadopago" => "MercadoPago"
  }.freeze

  GATEWAY_URLS = {
    "pagarme" => "https://pagar.me",
    "stripe" => "https://stripe.com",
    "adyen" => "https://adyen.com",
    "mercadopago" => "https://mercadopago.com"
  }.freeze

  GATEWAY_API_VERSIONS = {
    "pagarme" => "v5",
    "stripe" => "2023-10-16",
    "adyen" => "v70",
    "mercadopago" => "v1"
  }.freeze

  module_function

  def supported?(gateway)
    SUPPORTED_GATEWAYS.include?(gateway.to_s.downcase)
  end

  def gateway_name(gateway)
    GATEWAY_NAMES[gateway.to_s.downcase]
  end

  def gateway_url(gateway)
    GATEWAY_URLS[gateway.to_s.downcase]
  end

  def api_version(gateway)
    GATEWAY_API_VERSIONS[gateway.to_s.downcase]
  end

  def all
    SUPPORTED_GATEWAYS
  end

  def all_names
    GATEWAY_NAMES
  end

  def normalize(gateway)
    gateway.to_s.downcase.strip
  end

  def validate_and_normalize(gateway)
    normalized = normalize(gateway)
    supported?(normalized) ? normalized : nil
  end
end
