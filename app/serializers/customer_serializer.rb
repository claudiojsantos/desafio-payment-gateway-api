# frozen_string_literal: true

# Plain Old Ruby Object (PORO) Serializer for Customer
# Converts Customer model to JSON-API compliant hash
#
# Usage:
#   customer = Customer.find(1)
#   CustomerSerializer.new(customer).as_json
#   # => { id: 1, external_ref: "cust_001", email: "...", ... }
#
#   # Collection
#   customers = Customer.all
#   customers.map { |c| CustomerSerializer.new(c).as_json }
class CustomerSerializer
  attr_reader :customer

  def initialize(customer)
    @customer = customer
  end

  def as_json(_options = {})
    {
      id: customer.id,
      external_ref: customer.external_ref,
      email: customer.email,
      name: customer.name,
      doc_number: customer.doc_number,
      phone: customer.phone,
      gateway_provider: customer.gateway_provider,
      gateway_customer_id: customer.gateway_customer_id,
      metadata: customer.metadata,
      created_at: customer.created_at&.iso8601,
      updated_at: customer.updated_at&.iso8601
    }
  end

  def self.collection(customers)
    customers.map { |customer| new(customer).as_json }
  end
end
