class CreatePaymentMethods < ActiveRecord::Migration[8.0]
  def change
    create_table :payment_methods do |t|
      t.bigint :tenant_id, null: false
      t.string :product_code, null: false
      t.references :customer, null: false, foreign_key: true
      t.string :pagarme_pm_token
      t.string :brand
      t.string :last4
      t.integer :exp_month
      t.integer :exp_year
      t.boolean :default, default: false, null: false

      t.timestamps
    end

    add_index :payment_methods, [ :tenant_id, :product_code, :customer_id ], name: "idx_payment_methods_tenant_product_customer"
    add_index :payment_methods, [ :customer_id, :default ], where: '"default" = true', name: "idx_payment_methods_customer_default"
    add_index :payment_methods, :pagarme_pm_token, unique: true, where: "pagarme_pm_token IS NOT NULL"
  end
end
