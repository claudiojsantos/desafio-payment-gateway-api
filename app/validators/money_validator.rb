# frozen_string_literal: true

# Custom validator for monetary values (stored as cents)
# Validates that amount is positive and within reasonable limits
#
# Usage in models:
#   validates :amount_cents, money: true
#   validates :amount_cents, money: { minimum: 100, maximum: 1_000_000_00 }
class MoneyValidator < ActiveModel::EachValidator
  DEFAULT_MINIMUM = 1          # 1 cent
  DEFAULT_MAXIMUM = 999_999_99 # ~10 million BRL

  def validate_each(record, attribute, value)
    return if value.blank? && options[:allow_blank]

    if value.blank?
      record.errors.add(attribute, :blank, **options)
      return
    end

    validate_type(record, attribute, value)
    validate_positive(record, attribute, value)
    validate_minimum(record, attribute, value)
    validate_maximum(record, attribute, value)
  end

  private

  def validate_type(record, attribute, value)
    return if value.is_a?(Integer) || value.is_a?(Numeric)

    record.errors.add(
      attribute,
      :not_a_number,
      **options.merge(message: "must be a numeric value")
    )
  end

  def validate_positive(record, attribute, value)
    return unless value.is_a?(Numeric)
    return if value.positive?

    record.errors.add(
      attribute,
      :not_positive,
      **options.merge(message: "must be greater than zero")
    )
  end

  def validate_minimum(record, attribute, value)
    return unless value.is_a?(Numeric)

    minimum = options[:minimum] || DEFAULT_MINIMUM
    return if value >= minimum

    record.errors.add(
      attribute,
      :too_small,
      **options.merge(
        message: "must be at least #{format_money(minimum)}",
        minimum: minimum
      )
    )
  end

  def validate_maximum(record, attribute, value)
    return unless value.is_a?(Numeric)

    maximum = options[:maximum] || DEFAULT_MAXIMUM
    return if value <= maximum

    record.errors.add(
      attribute,
      :too_large,
      **options.merge(
        message: "must be at most #{format_money(maximum)}",
        maximum: maximum
      )
    )
  end

  def format_money(cents)
    "R$ #{sprintf('%.2f', cents / 100.0)}"
  end

  def self.to_cents(reais)
    (reais.to_f * 100).round
  end

  def self.to_reais(cents)
    cents.to_f / 100
  end

  def self.format(cents)
    "R$ #{sprintf('%.2f', cents / 100.0)}"
  end
end
