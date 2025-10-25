class AddConsolidatedInvoiceToInvoices < ActiveRecord::Migration[8.0]
  def change
    add_reference :invoices, :consolidated_invoice, foreign_key: true, index: true
  end
end
