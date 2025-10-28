# frozen_string_literal: true

# Concern that provides status check methods for transactional models
# Automatically generates predicate methods based on the status attribute
#
# Usage:
#   class Invoice < ApplicationRecord
#     include StatusCheckable
#     status_values :draft, :pending, :paid, :canceled, :overdue
#   end
#
# This will generate methods:
#   invoice.draft?    # => true if status == 'draft'
#   invoice.pending?  # => true if status == 'pending'
#   # ... and so on
module StatusCheckable
  extend ActiveSupport::Concern

  class_methods do
    def status_values(*statuses)
      statuses.each do |status_name|
        define_method("#{status_name}?") do
          status == status_name.to_s
        end
      end
    end
  end
end
