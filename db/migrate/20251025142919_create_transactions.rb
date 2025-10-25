class CreateTransactions < ActiveRecord::Migration[8.0]
  def change
    create_table :transactions do |t|
      t.bigint :tenant_id, null: false
      t.references :product, null: false, foreign_key: true
      t.references :payment, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :status, null: false
      t.string :pagarme_tx_id
      t.jsonb :raw, default: {}

      t.timestamps
    end

    add_index :transactions, [ :tenant_id, :product_id, :payment_id ], name: "idx_transactions_tenant_product_payment"
    add_index :transactions, [ :tenant_id, :product_id, :kind ], name: "idx_transactions_tenant_product_kind"
    add_index :transactions, :pagarme_tx_id, unique: true, where: "pagarme_tx_id IS NOT NULL"

    add_check_constraint :transactions, "kind IN ('auth', 'capture', 'refund', 'void')", name: "transactions_kind_valid"
    add_check_constraint :transactions, "status IN ('pending', 'approved', 'declined', 'error', 'canceled')", name: "transactions_status_valid"
  end
end
