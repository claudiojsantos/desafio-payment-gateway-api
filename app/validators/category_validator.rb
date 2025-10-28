# frozen_string_literal: true

# Custom validator for category/status attributes across multiple models
# Validates that category or status is one of the supported values for each model type
#
# Supports models:
#   - Lookup tables: ChargeType, PaymentStatus, SubscriptionStatus, InvoiceStatus (validate :category)
#   - Transactional models: Subscription, Invoice (validate :status)
#
# Usage in models:
#   validates :category, category: true                           # Auto-detects scope from model name
#   validates :category, category: { scope: :charge_type }        # Explicit scope
#   validates :status, category: { scope: :subscription }         # For transactional models
#   validates :status, category: { scope: :invoice }              # For transactional models
class CategoryValidator < ActiveModel::EachValidator
  CHARGE_TYPE_CATEGORIES = %w[one_time recurring installment].freeze
  PAYMENT_STATUS_CATEGORIES = %w[pending success failed reversed].freeze
  SUBSCRIPTION_STATUS_CATEGORIES = %w[pending active inactive suspended canceled].freeze
  INVOICE_STATUS_CATEGORIES = %w[open closed canceled].freeze
  SUBSCRIPTION_STATUSES = %w[pending active inactive suspended canceled].freeze
  INVOICE_STATUSES = %w[draft pending paid canceled overdue].freeze
  TRANSACTION_TYPE_DIRECTIONS = %w[debit credit].freeze

  CATEGORY_SCOPES = {
    charge_type: CHARGE_TYPE_CATEGORIES,
    payment_status: PAYMENT_STATUS_CATEGORIES,
    subscription_status: SUBSCRIPTION_STATUS_CATEGORIES,
    invoice_status: INVOICE_STATUS_CATEGORIES,
    subscription: SUBSCRIPTION_STATUSES,
    invoice: INVOICE_STATUSES,
    transaction_type_direction: TRANSACTION_TYPE_DIRECTIONS
  }.freeze

  def validate_each(record, attribute, value)
    return if value.blank? && options[:allow_blank]

    if value.blank?
      record.errors.add(attribute, :blank, **options)
      return
    end

    normalized_value = normalize(value)
    valid_categories = determine_valid_categories(record)

    validate_category(record, attribute, normalized_value, valid_categories)
  end

  private

  def validate_category(record, attribute, value, valid_categories)
    return if valid_categories.include?(value)

    record.errors.add(
      attribute,
      :invalid_category,
      **options.merge(
        message: "must be one of: #{valid_categories.join(', ')}",
        valid_categories: valid_categories
      )
    )
  end

  def normalize(value)
    value.to_s.downcase.strip
  end

  def determine_valid_categories(record)
    scope = options[:scope]

    if scope
      CATEGORY_SCOPES[scope] || raise(ArgumentError, "Unknown category scope: #{scope}")
    else
      model_name = record.class.name.underscore.to_sym
      CATEGORY_SCOPES[model_name] || raise(ArgumentError, "No categories defined for #{record.class.name}")
    end
  end

  def self.valid?(category, scope:)
    categories = CATEGORY_SCOPES[scope] || []
    categories.include?(category.to_s.downcase)
  end

  def self.all(scope:)
    CATEGORY_SCOPES[scope] || []
  end
end
