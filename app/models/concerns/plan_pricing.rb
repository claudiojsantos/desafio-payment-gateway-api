# frozen_string_literal: true

# PlanPricing concern
#
# Adds pricing-related methods to models that store monetary values in cents.
#
# Requirements:
#   - Model must have `amount_cents` column (integer)
#
# Usage:
#   class Plan < ApplicationRecord
#     include PlanPricing
#   end
#
#   plan.amount_formatted  # => "R$ 99.90"
#
module PlanPricing
  extend ActiveSupport::Concern

  def amount_formatted
    MoneyValidator.format(amount_cents)
  end
end
