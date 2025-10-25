class CreatePayments < ActiveRecord::Migration[8.0]
  def change
    create_table :payments do |t|
      t.bigint :tenant_id, null: false
      t.references :product, null: false, foreign_key: true
      t.string :external_id, null: false
      t.references :customer, null: false, foreign_key: true
      t.references :payment_method, foreign_key: true
      t.string :gateway_provider, null: false, default: 'pagarme'
      t.bigint :amount_cents, null: false
      t.string :currency, default: "BRL", null: false
      t.string :status, null: false
      t.string :gateway_charge_id
      t.jsonb :gateway_response, default: {}
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :payments, [ :tenant_id, :product_id, :external_id ], unique: true, name: "idx_payments_tenant_product_external"
    add_index :payments, [ :tenant_id, :product_id, :status ], name: "idx_payments_tenant_product_status"
    add_index :payments, [ :tenant_id, :product_id, :created_at ], name: "idx_payments_tenant_product_created"
    add_index :payments, [ :tenant_id, :gateway_provider, :status ], name: "idx_payments_tenant_gateway_status"
    add_index :payments, :gateway_charge_id, unique: true, where: "gateway_charge_id IS NOT NULL"

    add_check_constraint :payments, "amount_cents > 0", name: "payments_amount_cents_positive"
    add_check_constraint :payments, "status IN ('created', 'processing', 'authorized', 'paid', 'failed', 'refunded', 'canceled')", name: "payments_status_valid"
    add_check_constraint :payments, "currency IN ('BRL', 'USD', 'EUR')", name: "payments_currency_valid"
    add_check_constraint :payments, "gateway_provider IN ('pagarme', 'stripe', 'adyen', 'mercadopago')", name: "payments_gateway_provider_valid"
  end
end
