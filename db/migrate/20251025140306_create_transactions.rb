class CreateTransactions < ActiveRecord::Migration[8.0]
  def change
    create_table :transactions do |t|
      t.bigint :tenant_id, null: false
      t.string :product_code, null: false
      t.references :payment, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :status, null: false
      t.string :pagarme_tx_id
      t.jsonb :raw, default: {}

      t.timestamps
    end

    add_index :transactions, [ :tenant_id, :product_code, :payment_id ], name: "idx_transactions_tenant_product_payment"
    add_index :transactions, [ :tenant_id, :product_code, :kind ], name: "idx_transactions_tenant_product_kind"
    add_index :transactions, :pagarme_tx_id, unique: true, where: "pagarme_tx_id IS NOT NULL"
  end
end
