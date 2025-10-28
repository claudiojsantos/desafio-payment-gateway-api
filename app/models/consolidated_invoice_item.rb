class ConsolidatedInvoiceItem < ApplicationRecord
  belongs_to :consolidated_invoice
  belongs_to :invoice

  validates :consolidated_invoice_id, presence: true
  validates :invoice_id, presence: true, uniqueness: true

  scope :for_consolidated_invoice, ->(invoice) { where(consolidated_invoice: invoice) }
  scope :for_invoice, ->(invoice) { where(invoice: invoice) }
end
