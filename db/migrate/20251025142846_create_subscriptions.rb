class CreateSubscriptions < ActiveRecord::Migration[8.0]
  def change
    create_table :subscriptions do |t|
      t.bigint :tenant_id, null: false
      t.references :product, null: false, foreign_key: true
      t.string :external_id, null: false
      t.references :customer, null: false, foreign_key: true
      t.references :plan, null: false, foreign_key: true
      t.string :gateway_provider, null: false, default: 'pagarme'
      t.string :status, null: false
      t.string :gateway_subscription_id
      t.datetime :current_period_start
      t.datetime :current_period_end
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :subscriptions, [ :tenant_id, :product_id, :external_id ], unique: true, name: "idx_subscriptions_tenant_product_external"
    add_index :subscriptions, [ :tenant_id, :product_id, :status ], name: "idx_subscriptions_tenant_product_status"
    add_index :subscriptions, [ :tenant_id, :gateway_provider, :status ], name: "idx_subscriptions_tenant_gateway_status"
    add_index :subscriptions, :gateway_subscription_id, unique: true, where: "gateway_subscription_id IS NOT NULL", name: "idx_subscriptions_gateway_subscription_id"

    add_check_constraint :subscriptions, "status IN ('pending', 'active', 'past_due', 'canceled', 'expired')", name: "subscriptions_status_valid"
    add_check_constraint :subscriptions, "current_period_end IS NULL OR current_period_start IS NULL OR current_period_end > current_period_start", name: "subscriptions_period_dates_valid"
    add_check_constraint :subscriptions, "gateway_provider IN ('pagarme', 'stripe', 'adyen', 'mercadopago')", name: "subscriptions_gateway_provider_valid"
  end
end
