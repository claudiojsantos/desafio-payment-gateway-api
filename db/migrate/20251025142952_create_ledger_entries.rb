class CreateLedgerEntries < ActiveRecord::Migration[8.0]
  def change
    create_table :ledger_entries do |t|
      t.bigint :tenant_id, null: false
      t.references :product, null: false, foreign_key: true
      t.string :source_type, null: false
      t.bigint :source_id, null: false
      t.bigint :amount_cents, null: false
      t.bigint :fee_cents, default: 0, null: false
      t.bigint :net_cents, null: false
      t.string :direction, null: false
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :ledger_entries, [ :tenant_id, :product_id, :occurred_at ], name: "idx_ledger_entries_tenant_product_occurred"
    add_index :ledger_entries, [ :source_type, :source_id ], name: "idx_ledger_entries_source"
    add_index :ledger_entries, [ :tenant_id, :product_id, :direction ], name: "idx_ledger_entries_tenant_product_direction"

    add_check_constraint :ledger_entries, "amount_cents > 0", name: "ledger_entries_amount_cents_positive"
    add_check_constraint :ledger_entries, "fee_cents >= 0", name: "ledger_entries_fee_cents_non_negative"
    add_check_constraint :ledger_entries, "direction IN ('debit', 'credit')", name: "ledger_entries_direction_valid"
    add_check_constraint :ledger_entries, "net_cents = amount_cents - fee_cents", name: "ledger_entries_net_calculation"
  end
end
