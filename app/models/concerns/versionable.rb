# frozen_string_literal: true

# Versionable concern - provides versioning behavior for models
# This concern adds methods to manage versions of records (e.g., Plans)
#
# Requirements:
#   - Model must have `version` column (integer)
#   - Model must have unique constraint on version per entity
#
# Usage:
#   class Plan < ApplicationRecord
#     include Versionable
#
#     versionable_scope :tenant_id, :product_id, :code
#   end
#
#   plan.bump_version!  # Creates new version
#   Plan.current_versions  # Latest versions only
module Versionable
  extend ActiveSupport::Concern

  included do
    class_attribute :version_scope_attributes, default: []

    validates :version, presence: true, numericality: { only_integer: true, greater_than: 0 }

    scope :by_version, ->(version) { where(version: version) }
    scope :latest_version, -> {
      select("DISTINCT ON (#{version_scope_columns}) *")
        .order("#{version_scope_columns}, #{table_name}.version DESC")
    }

    before_validation :set_default_version, on: :create
  end

  class_methods do
    def versionable_scope(*attributes)
      self.version_scope_attributes = attributes
    end

    def version_scope_columns
      version_scope_attributes.map { |attr| "#{table_name}.#{attr}" }.join(", ")
    end

    def find_latest_version(**scope_values)
      where(scope_values).order(version: :desc).first
    end

    def current_versions
      latest_version
    end
  end

  def next_version_number
    scope_conditions = version_scope_attributes.to_h { |attr| [ attr, send(attr) ] }
    max_version = self.class.where(scope_conditions).maximum(:version) || 0
    max_version + 1
  end

  def latest_version?
    scope_conditions = version_scope_attributes.to_h { |attr| [ attr, send(attr) ] }
    latest = self.class.where(scope_conditions).maximum(:version)
    version == latest
  end

  def first_version?
    version == 1
  end

  def bump_version!(attributes = {})
    raise "Cannot bump version of unsaved record" unless persisted?

    new_version = dup
    new_version.version = next_version_number
    new_version.assign_attributes(attributes) if attributes.present?
    new_version.save!
    new_version
  end

  def all_versions
    scope_conditions = version_scope_attributes.to_h { |attr| [ attr, send(attr) ] }
    self.class.where(scope_conditions).order(version: :asc)
  end

  def previous_version
    scope_conditions = version_scope_attributes.to_h { |attr| [ attr, send(attr) ] }
    self.class.where(scope_conditions).where("version < ?", version).order(version: :desc).first
  end

  def next_version
    scope_conditions = version_scope_attributes.to_h { |attr| [ attr, send(attr) ] }
    self.class.where(scope_conditions).where("version > ?", version).order(version: :asc).first
  end

  def version_count
    scope_conditions = version_scope_attributes.to_h { |attr| [ attr, send(attr) ] }
    self.class.where(scope_conditions).count
  end

  def version_label
    "v#{version}"
  end

  private

  def set_default_version
    self.version ||= next_version_number
  end
end
