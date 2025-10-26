# frozen_string_literal: true

# Custom validator for phone numbers in E.164 format
# E.164 format: +[country code][subscriber number]
# Example: +5511999887766 (Brazil), +14155552671 (USA)
#
# Usage in models:
#   validates :phone, phone: true
#   validates :phone, phone: { allow_blank: true }
class PhoneValidator < ActiveModel::EachValidator
  # E.164 format regex
  # - Must start with +
  # - Followed by 1-15 digits
  # - First digit after + cannot be 0
  E164_REGEX = /\A\+[1-9]\d{1,14}\z/

  # Common country codes for validation
  COUNTRY_CODES = {
    "55" => "Brazil",
    "1" => "USA/Canada",
    "44" => "UK",
    "33" => "France",
    "49" => "Germany",
    "34" => "Spain",
    "39" => "Italy",
    "52" => "Mexico",
    "54" => "Argentina"
  }.freeze

  def validate_each(record, attribute, value)
    return if value.blank? && options[:allow_blank]

    if value.blank?
      record.errors.add(attribute, :blank, **options)
      return
    end

    normalized_phone = normalize_phone(value)

    validate_format(record, attribute, normalized_phone)
    validate_length(record, attribute, normalized_phone)
  end

  private

  def validate_format(record, attribute, phone)
    return if phone.match?(E164_REGEX)

    record.errors.add(
      attribute,
      :invalid_format,
      **options.merge(message: "must be in E.164 format (e.g., +5511999887766)")
    )
  end

  def validate_length(record, attribute, phone)
    # E.164 allows max 15 digits + 1 for '+'
    return unless phone.length > 16

    record.errors.add(
      attribute,
      :too_long,
      **options.merge(message: "is too long (maximum is 15 digits)")
    )
  end

  def normalize_phone(phone)
    # Remove all non-digit characters except leading +
    normalized = phone.to_s.gsub(/[^\d+]/, "")

    # Add + if not present
    normalized = "+#{normalized}" unless normalized.start_with?("+")

    normalized
  end

  # Class method to extract country code
  def self.extract_country_code(phone)
    normalized = phone.to_s.gsub(/[^\d+]/, "")
    normalized = "+#{normalized}" unless normalized.start_with?("+")

    # Try to match known country codes
    COUNTRY_CODES.keys.each do |code|
      return code if normalized[1..].start_with?(code)
    end

    nil
  end

  # Class method to get country name from phone
  def self.country_name(phone)
    code = extract_country_code(phone)
    COUNTRY_CODES[code]
  end
end
