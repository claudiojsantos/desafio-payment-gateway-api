class CreateDunningAttempts < ActiveRecord::Migration[8.0]
  def change
    create_table :dunning_attempts do |t|
      t.references :subscription, null: false, foreign_key: true
      t.references :invoice, null: false, foreign_key: true
      t.integer :attempt_no, null: false
      t.datetime :scheduled_for, null: false
      t.string :status, null: false
      t.string :reason

      t.timestamps
    end

    add_index :dunning_attempts, [ :subscription_id, :invoice_id, :attempt_no ], unique: true, name: "idx_dunning_attempts_sub_inv_attempt"
    add_index :dunning_attempts, [ :status, :scheduled_for ], name: "idx_dunning_attempts_status_scheduled"

    add_check_constraint :dunning_attempts, "attempt_no > 0", name: "dunning_attempts_attempt_no_positive"
    add_check_constraint :dunning_attempts, "status IN ('pending', 'processing', 'completed', 'failed', 'canceled')", name: "dunning_attempts_status_valid"
  end
end
