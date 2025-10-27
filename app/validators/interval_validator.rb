# frozen_string_literal: true

# Custom validator for billing intervals
# Validates that interval is one of the supported values
#
# Usage in models:
#   validates :interval, interval: true
class IntervalValidator < ActiveModel::EachValidator
  VALID_INTERVALS = %w[daily weekly monthly yearly].freeze

  INTERVAL_DETAILS = {
    "daily" => { days: 1, label: "Daily", multiplier: 365 },
    "weekly" => { days: 7, label: "Weekly", multiplier: 52 },
    "monthly" => { days: 30, label: "Monthly", multiplier: 12 },
    "yearly" => { days: 365, label: "Yearly", multiplier: 1 }
  }.freeze

  def validate_each(record, attribute, value)
    return if value.blank? && options[:allow_blank]

    if value.blank?
      record.errors.add(attribute, :blank, **options)
      return
    end

    normalized_value = normalize(value)

    validate_supported(record, attribute, normalized_value)
  end

  private

  def validate_supported(record, attribute, value)
    return if VALID_INTERVALS.include?(value)

    record.errors.add(
      attribute,
      :invalid_interval,
      **options.merge(
        message: "must be one of: #{VALID_INTERVALS.join(', ')}",
        valid_intervals: VALID_INTERVALS
      )
    )
  end

  def normalize(value)
    value.to_s.downcase.strip
  end

  def self.valid?(interval)
    VALID_INTERVALS.include?(interval.to_s.downcase)
  end

  def self.all
    VALID_INTERVALS
  end

  def self.details(interval)
    INTERVAL_DETAILS[interval.to_s.downcase]
  end

  def self.label(interval)
    INTERVAL_DETAILS.dig(interval.to_s.downcase, :label) || interval.to_s.titleize
  end

  def self.days_in(interval)
    INTERVAL_DETAILS.dig(interval.to_s.downcase, :days) || 30
  end

  def self.yearly_multiplier(interval)
    INTERVAL_DETAILS.dig(interval.to_s.downcase, :multiplier) || 12
  end

  def self.to_monthly(amount, interval)
    multiplier = yearly_multiplier(interval)
    (amount * multiplier / 12.0).round
  end

  def self.to_yearly(amount, interval)
    multiplier = yearly_multiplier(interval)
    amount * multiplier
  end
end
