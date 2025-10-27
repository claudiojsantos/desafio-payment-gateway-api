class CreatePaymentStatusesAndMappings < ActiveRecord::Migration[8.0]
  def change
    create_table :payment_statuses do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :category, null: false
      t.text :description
      t.boolean :final_state, default: false, null: false
      t.timestamps
    end

    add_index :payment_statuses, :code, unique: true
    add_index :payment_statuses, :category
    add_check_constraint :payment_statuses, "category IN ('pending', 'success', 'failed', 'reversed')", name: "payment_statuses_category_valid"

    create_table :subscription_statuses do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :category, null: false
      t.text :description
      t.boolean :billable, default: true, null: false
      t.timestamps
    end

    add_index :subscription_statuses, :code, unique: true
    add_index :subscription_statuses, :category
    add_check_constraint :subscription_statuses, "category IN ('active', 'inactive', 'suspended')", name: "subscription_statuses_category_valid"

    create_table :invoice_statuses do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :category, null: false
      t.text :description
      t.boolean :payable, default: true, null: false
      t.timestamps
    end

    add_index :invoice_statuses, :code, unique: true
    add_index :invoice_statuses, :category
    add_check_constraint :invoice_statuses, "category IN ('open', 'closed', 'canceled')", name: "invoice_statuses_category_valid"

    create_table :transaction_types do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :direction, null: false
      t.text :description
      t.timestamps
    end

    add_index :transaction_types, :code, unique: true
    add_check_constraint :transaction_types, "direction IN ('debit', 'credit')", name: "transaction_types_direction_valid"

    create_table :gateway_status_mappings do |t|
      t.string :gateway_provider, null: false
      t.string :entity_type, null: false
      t.string :gateway_status, null: false
      t.string :canonical_status, null: false
      t.text :notes
      t.timestamps
    end

    add_index :gateway_status_mappings, [ :gateway_provider, :entity_type, :gateway_status ],
              unique: true, name: "idx_gateway_mappings_provider_entity_status"
    add_index :gateway_status_mappings, [ :entity_type, :canonical_status ],
              name: "idx_gateway_mappings_entity_canonical"
    add_check_constraint :gateway_status_mappings, "gateway_provider IN ('pagarme', 'stripe', 'adyen', 'mercadopago')",
                         name: "gateway_status_mappings_provider_valid"
    add_check_constraint :gateway_status_mappings, "entity_type IN ('Payment', 'Subscription', 'Invoice', 'Transaction')",
                         name: "gateway_status_mappings_entity_type_valid"
  end
end
