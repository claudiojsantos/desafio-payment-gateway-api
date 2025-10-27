# frozen_string_literal: true

# IntervalQueries concern
#
# Adds interval-related methods to models that have an `interval` field.
#
# Requirements:
#   - Model must have `interval` column (string)
#
# Usage:
#   class Plan < ApplicationRecord
#     include IntervalQueries
#   end
#
#   plan.interval_label  # => "Monthly"
#
module IntervalQueries
  extend ActiveSupport::Concern

  def interval_label
    IntervalValidator.label(interval)
  end
end
