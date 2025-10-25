class CreateWebhookEvents < ActiveRecord::Migration[8.0]
  def change
    create_table :webhook_events do |t|
      t.bigint :tenant_id, null: false
      t.references :product, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :signature
      t.jsonb :payload, null: false, default: {}
      t.datetime :processed_at
      t.string :idempotency_key, null: false

      t.timestamps
    end

    add_index :webhook_events, [ :tenant_id, :product_id, :idempotency_key ], unique: true, name: "idx_webhook_events_tenant_product_idem"
    add_index :webhook_events, [ :tenant_id, :product_id, :kind ], name: "idx_webhook_events_tenant_product_kind"
    add_index :webhook_events, [ :tenant_id, :product_id, :processed_at ], name: "idx_webhook_events_tenant_product_processed"
  end
end
