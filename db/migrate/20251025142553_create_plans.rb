class CreatePlans < ActiveRecord::Migration[8.0]
  def change
    create_table :plans do |t|
      t.bigint :tenant_id, null: false
      t.references :product, null: false, foreign_key: true
      t.string :code, null: false
      t.integer :version, default: 1, null: false
      t.bigint :amount_cents, null: false
      t.string :interval, null: false
      t.jsonb :metadata, default: {}
      t.boolean :active, default: true, null: false

      t.timestamps
    end

    add_index :plans, [ :tenant_id, :product_id, :code, :version ], unique: true, name: "idx_plans_tenant_product_code_version"
    add_index :plans, [ :tenant_id, :product_id, :active ], name: "idx_plans_tenant_product_active"

    add_check_constraint :plans, "amount_cents > 0", name: "plans_amount_cents_positive"
    add_check_constraint :plans, "version > 0", name: "plans_version_positive"
    add_check_constraint :plans, "interval IN ('daily', 'weekly', 'monthly', 'yearly')", name: "plans_interval_valid"
  end
end
