class CreateConsolidatedInvoices < ActiveRecord::Migration[8.0]
  def change
    create_table :consolidated_invoices do |t|
      t.bigint :tenant_id, null: false
      t.references :customer, null: false, foreign_key: true
      t.references :billable_context, polymorphic: true
      t.string :external_id, null: false
      t.bigint :total_amount_cents, null: false
      t.string :status, null: false
      t.date :due_date, null: false
      t.string :pagarme_charge_id
      t.string :billing_period
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :consolidated_invoices, [ :tenant_id, :external_id ], unique: true, name: "idx_consolidated_invoices_tenant_external"
    add_index :consolidated_invoices, [ :tenant_id, :customer_id, :billing_period ], name: "idx_consolidated_invoices_tenant_customer_period"
    add_index :consolidated_invoices, [ :billable_context_type, :billable_context_id ], name: "idx_consolidated_invoices_context"
    add_index :consolidated_invoices, [ :tenant_id, :status ], name: "idx_consolidated_invoices_tenant_status"
    add_index :consolidated_invoices, :pagarme_charge_id, unique: true, where: "pagarme_charge_id IS NOT NULL"

    add_check_constraint :consolidated_invoices, "total_amount_cents > 0", name: "consolidated_invoices_amount_positive"
    add_check_constraint :consolidated_invoices, "status IN ('pending', 'paid', 'failed', 'canceled', 'void')", name: "consolidated_invoices_status_valid"
  end
end
