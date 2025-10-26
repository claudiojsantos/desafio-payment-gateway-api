# frozen_string_literal: true

# Custom validator for gateway provider field
# Ensures consistency across all models that use gateway_provider
#
# This validator uses GatewayConfiguration as the single source of truth
# for supported gateways.
#
# Usage in models:
#   validates :gateway_provider, gateway_provider: true
class GatewayProviderValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    return if value.blank? && options[:allow_blank]

    if value.blank?
      record.errors.add(attribute, :blank, **options)
      return
    end

    normalized_value = GatewayConfiguration.normalize(value)

    validate_supported(record, attribute, normalized_value)
  end

  private

  def validate_supported(record, attribute, value)
    return if GatewayConfiguration.supported?(value)

    record.errors.add(
      attribute,
      :unsupported_gateway,
      **options.merge(
        message: "must be one of: #{GatewayConfiguration.all.join(', ')}",
        supported_gateways: GatewayConfiguration.all
      )
    )
  end

  def self.supported?(gateway)
    GatewayConfiguration.supported?(gateway)
  end

  def self.supported_gateways
    GatewayConfiguration.all
  end
end
