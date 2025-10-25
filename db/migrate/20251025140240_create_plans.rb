class CreatePlans < ActiveRecord::Migration[8.0]
  def change
    create_table :plans do |t|
      t.bigint :tenant_id, null: false
      t.string :product_code, null: false
      t.string :code, null: false
      t.integer :version, default: 1, null: false
      t.bigint :amount_cents, null: false
      t.string :interval, null: false
      t.jsonb :metadata, default: {}
      t.boolean :active, default: true, null: false

      t.timestamps
    end

    add_index :plans, [ :tenant_id, :product_code, :code, :version ], unique: true, name: "idx_plans_tenant_product_code_version"
    add_index :plans, [ :tenant_id, :product_code, :active ], name: "idx_plans_tenant_product_active"
  end
end
