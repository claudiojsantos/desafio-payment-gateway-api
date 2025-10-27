class FixInvoiceStatusConstraint < ActiveRecord::Migration[8.0]
  def up
    remove_check_constraint :invoices, name: "invoices_status_valid"

    execute <<-SQL
      UPDATE invoices
      SET status = CASE
        WHEN status = 'open' THEN 'pending'
        WHEN status = 'uncollectible' THEN 'overdue'
        WHEN status = 'void' THEN 'canceled'
        ELSE status
      END
      WHERE status IN ('open', 'uncollectible', 'void');
    SQL

    add_check_constraint :invoices,
                        "status IN ('draft', 'pending', 'paid', 'canceled', 'overdue')",
                        name: "invoices_status_valid"
  end

  def down
    remove_check_constraint :invoices, name: "invoices_status_valid"

    add_check_constraint :invoices,
                        "status IN ('open', 'paid', 'uncollectible', 'canceled', 'void')",
                        name: "invoices_status_valid"
  end
end
