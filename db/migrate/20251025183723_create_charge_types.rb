class CreateChargeTypes < ActiveRecord::Migration[8.0]
  def change
    create_table :charge_types do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :category, null: false
      t.text :description
      t.boolean :requires_subscription, default: false, null: false
      t.boolean :active, default: true, null: false

      t.timestamps
    end

    add_index :charge_types, :code, unique: true
    add_index :charge_types, :category
    add_index :charge_types, :active

    add_check_constraint :charge_types, "category IN ('one_time', 'recurring', 'installment')",
                         name: "charge_types_category_valid"
  end
end
