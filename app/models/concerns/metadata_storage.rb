# frozen_string_literal: true

# MetadataStorage concern - provides convenient methods for JSONB metadata field
# This concern adds helper methods to work with JSONB metadata columns
#
# Usage:
#   class Customer < ApplicationRecord
#     include MetadataStorage
#   end
#
#   customer.get_metadata(:key)
#   customer.set_metadata(:key, value)
#   customer.merge_metadata(key1: value1, key2: value2)
#   customer.delete_metadata(:key)
module MetadataStorage
  extend ActiveSupport::Concern

  def get_metadata(key)
    metadata&.dig(key.to_s)
  end

  def set_metadata(key, value)
    self.metadata ||= {}
    self.metadata[key.to_s] = value
  end

  def set_metadata!(key, value)
    set_metadata(key, value)
    save!
  end

  def merge_metadata(hash)
    self.metadata ||= {}
    self.metadata.merge!(hash.transform_keys(&:to_s))
  end

  def merge_metadata!(hash)
    merge_metadata(hash)
    save!
  end

  def delete_metadata(key)
    return nil if metadata.blank?

    metadata.delete(key.to_s)
  end

  def metadata_key?(key)
    metadata&.key?(key.to_s) || false
  end

  def metadata_keys
    metadata&.keys || []
  end

  def clear_metadata!
    self.metadata = {}
  end

  def metadata_symbolized
    metadata&.symbolize_keys || {}
  end
end
