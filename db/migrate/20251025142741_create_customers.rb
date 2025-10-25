class CreateCustomers < ActiveRecord::Migration[8.0]
  def change
    create_table :customers do |t|
      t.bigint :tenant_id, null: false
      t.string :external_ref, null: false
      t.string :gateway_provider, null: false, default: 'pagarme'
      t.string :gateway_customer_id
      t.string :email, null: false
      t.string :name, null: false
      t.string :doc_number, null: false
      t.string :phone
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :customers, [ :tenant_id, :external_ref ], unique: true, name: "idx_customers_tenant_external"
    add_index :customers, [ :tenant_id, :email ], unique: true, name: "idx_customers_tenant_email"
    add_index :customers, [ :tenant_id, :doc_number ], unique: true, name: "idx_customers_tenant_doc"
    add_index :customers, [ :tenant_id, :gateway_provider ], name: "idx_customers_tenant_gateway"
    add_index :customers, :gateway_customer_id, unique: true, where: "gateway_customer_id IS NOT NULL", name: "idx_customers_gateway_customer_id"

    add_check_constraint :customers, "email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'", name: "customers_email_format"
    add_check_constraint :customers, "length(doc_number) >= 11", name: "customers_doc_number_length"
    add_check_constraint :customers, "gateway_provider IN ('pagarme', 'stripe', 'adyen', 'mercadopago')", name: "customers_gateway_provider_valid"
  end
end
