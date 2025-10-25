class CreatePaymentMethods < ActiveRecord::Migration[8.0]
  def change
    create_table :payment_methods do |t|
      t.bigint :tenant_id, null: false
      t.references :customer, null: false, foreign_key: true
      t.string :gateway_provider, null: false, default: 'pagarme'
      t.string :gateway_token
      t.string :brand
      t.string :last4
      t.integer :exp_month
      t.integer :exp_year
      t.boolean :default, default: false, null: false

      t.timestamps
    end

    add_index :payment_methods, [ :tenant_id, :customer_id ], name: "idx_payment_methods_tenant_customer"
    add_index :payment_methods, [ :customer_id, :default ], where: '"default" = true', name: "idx_payment_methods_customer_default"
    add_index :payment_methods, [ :customer_id, :gateway_provider ], name: "idx_payment_methods_customer_gateway"
    add_index :payment_methods, :gateway_token, unique: true, where: "gateway_token IS NOT NULL", name: "idx_payment_methods_gateway_token"

    add_check_constraint :payment_methods, "exp_month BETWEEN 1 AND 12", name: "payment_methods_exp_month_valid"
    add_check_constraint :payment_methods, "exp_year >= EXTRACT(YEAR FROM CURRENT_DATE)", name: "payment_methods_exp_year_valid"
    add_check_constraint :payment_methods, "length(last4) = 4", name: "payment_methods_last4_length"
    add_check_constraint :payment_methods, "gateway_provider IN ('pagarme', 'stripe', 'adyen', 'mercadopago')", name: "payment_methods_gateway_provider_valid"
  end
end
