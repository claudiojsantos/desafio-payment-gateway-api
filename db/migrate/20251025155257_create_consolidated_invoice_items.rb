class CreateConsolidatedInvoiceItems < ActiveRecord::Migration[8.0]
  def change
    create_table :consolidated_invoice_items do |t|
      t.references :consolidated_invoice, null: false, foreign_key: true
      t.references :invoice, null: false, foreign_key: true

      t.timestamps
    end

    add_index :consolidated_invoice_items, :invoice_id, unique: true, name: "idx_consolidated_invoice_items_invoice_unique"
    add_index :consolidated_invoice_items, [ :consolidated_invoice_id, :invoice_id ], name: "idx_consolidated_invoice_items_both"
  end
end
