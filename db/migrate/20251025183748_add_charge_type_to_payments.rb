class AddChargeTypeToPayments < ActiveRecord::Migration[8.0]
  def change
    add_reference :payments, :charge_type, foreign_key: true, null: true
    add_index :payments, [ :tenant_id, :charge_type_id ], name: "idx_payments_tenant_charge_type"
  end
end
