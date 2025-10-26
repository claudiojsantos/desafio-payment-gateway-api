# frozen_string_literal: true

# Tenantable concern - provides multi-tenancy behavior
# This concern adds tenant scoping and validation to models
#
# Usage:
#   class Customer < ApplicationRecord
#     include Tenantable
#   end
#
#   Customer.for_tenant(1)
#   customer.belongs_to_tenant?(1)
module Tenantable
  extend ActiveSupport::Concern

  included do
    validates :tenant_id, presence: true

    scope :for_tenant, ->(tenant_id) { where(tenant_id: tenant_id) }
    scope :by_tenant, ->(tenant_id) { where(tenant_id: tenant_id) }
  end

  class_methods do
    def find_for_tenant(id, tenant_id)
      for_tenant(tenant_id).find_by(id: id)
    end

    def find_for_tenant!(id, tenant_id)
      for_tenant(tenant_id).find(id)
    end

    def create_for_tenant(tenant_id, attributes = {})
      create(attributes.merge(tenant_id: tenant_id))
    end

    def create_for_tenant!(tenant_id, attributes = {})
      create!(attributes.merge(tenant_id: tenant_id))
    end
  end

  def belongs_to_tenant?(tenant_id)
    self.tenant_id == tenant_id
  end

  def belongs_to_current_tenant?
    return false unless defined?(Current) && Current.respond_to?(:tenant_id)

    belongs_to_tenant?(Current.tenant_id)
  end
end
