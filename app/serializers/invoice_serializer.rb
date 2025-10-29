# frozen_string_literal: true

class InvoiceSerializer
  attr_reader :invoice

  def initialize(invoice)
    @invoice = invoice
  end

  def as_json(_options = {})
    {
      id: invoice.id,
      external_id: invoice.external_id,
      subscription_id: invoice.subscription_id,
      customer_id: invoice.customer_id,
      amount_cents: invoice.amount_cents,
      status: invoice.status,
      due_date: invoice.due_date&.iso8601,
      billing_period: invoice.billing_period,
      gateway_invoice_id: invoice.gateway_invoice_id,
      consolidated_invoice_id: invoice.consolidated_invoice_id,
      metadata: invoice.metadata,
      created_at: invoice.created_at&.iso8601,
      updated_at: invoice.updated_at&.iso8601
    }
  end

  def self.collection(invoices)
    invoices.map { |invoice| new(invoice).as_json }
  end
end
