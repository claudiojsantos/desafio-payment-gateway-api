class CreateInvoices < ActiveRecord::Migration[8.0]
  def change
    create_table :invoices do |t|
      t.bigint :tenant_id, null: false
      t.references :product, null: false, foreign_key: true
      t.string :external_id, null: false
      t.references :customer, null: false, foreign_key: true
      t.references :subscription, null: false, foreign_key: true
      t.bigint :amount_cents, null: false
      t.string :status, null: false
      t.date :due_date, null: false
      t.string :pagarme_charge_id
      t.string :billing_period
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :invoices, [ :tenant_id, :product_id, :external_id ], unique: true, name: "idx_invoices_tenant_product_external"
    add_index :invoices, [ :tenant_id, :product_id, :status ], name: "idx_invoices_tenant_product_status"
    add_index :invoices, [ :tenant_id, :product_id, :due_date ], name: "idx_invoices_tenant_product_due_date"
    add_index :invoices, [ :tenant_id, :product_id, :billing_period ], name: "idx_invoices_tenant_product_billing_period"
    add_index :invoices, :pagarme_charge_id, unique: true, where: "pagarme_charge_id IS NOT NULL"

    add_check_constraint :invoices, "amount_cents > 0", name: "invoices_amount_cents_positive"
    add_check_constraint :invoices, "status IN ('open', 'paid', 'uncollectible', 'canceled', 'void')", name: "invoices_status_valid"
    add_check_constraint :invoices, "due_date >= CURRENT_DATE - INTERVAL '1 year'", name: "invoices_due_date_not_too_old"
  end
end
