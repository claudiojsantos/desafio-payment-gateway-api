# frozen_string_literal: true

# Normalizable concern - provides field normalization behavior
# This concern handles automatic normalization of common fields like email, phone, etc.
#
# Usage:
#   class Customer < ApplicationRecord
#     include Normalizable
#
#     normalizes_email :email
#     normalizes_phone :phone
#     normalizes_document :doc_number
#   end
module Normalizable
  extend ActiveSupport::Concern

  class_methods do
    def normalizes_email(*attributes)
      attributes.each do |attribute|
        before_validation do
          value = send(attribute)
          send("#{attribute}=", value&.strip&.downcase) if value.present?
        end
      end
    end

    def normalizes_phone(*attributes)
      attributes.each do |attribute|
        before_validation do
          value = send(attribute)
          next if value.blank?

          normalized = value.gsub(/[^\d+]/, "")

          normalized = "+#{normalized}" if normalized[0] != "+" && !normalized.start_with?("00")

          send("#{attribute}=", normalized)
        end
      end
    end

    def normalizes_document(*attributes)
      attributes.each do |attribute|
        before_validation do
          value = send(attribute)
          send("#{attribute}=", value&.gsub(/\D/, "")) if value.present?
        end
      end
    end

    def normalizes(attribute, with:)
      before_validation do
        value = send(attribute)
        send("#{attribute}=", instance_exec(value, &with)) if value.present?
      end
    end
  end
end
