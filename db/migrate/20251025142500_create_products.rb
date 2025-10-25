class CreateProducts < ActiveRecord::Migration[8.0]
  def change
    create_table :products do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.text :description
      t.boolean :active, default: true, null: false
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :products, :code, unique: true
    add_index :products, :active

    add_check_constraint :products, "code IN ('PMS', 'RES', 'CHN')", name: "products_code_valid"
  end
end
