class CreateLedgerEntries < ActiveRecord::Migration[8.0]
  def change
    create_table :ledger_entries do |t|
      t.bigint :tenant_id, null: false
      t.string :product_code, null: false
      t.string :source_type, null: false
      t.bigint :source_id, null: false
      t.bigint :amount_cents, null: false
      t.bigint :fee_cents, default: 0, null: false
      t.bigint :net_cents, null: false
      t.string :direction, null: false
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :ledger_entries, [ :tenant_id, :product_code, :occurred_at ], name: "idx_ledger_entries_tenant_product_occurred"
    add_index :ledger_entries, [ :source_type, :source_id ], name: "idx_ledger_entries_source"
    add_index :ledger_entries, [ :tenant_id, :product_code, :direction ], name: "idx_ledger_entries_tenant_product_direction"
  end
end
