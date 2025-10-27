class FixSubscriptionStatusCategoryConstraint < ActiveRecord::Migration[8.0]
  def up
    # Remove o constraint antigo
    remove_check_constraint :subscription_statuses, name: "subscription_statuses_category_valid"

    # Atualiza os dados existentes se houver registros com categorias antigas
    execute <<-SQL
      UPDATE subscription_statuses
      SET category = 'inactive'
      WHERE category NOT IN ('pending', 'active', 'inactive', 'suspended', 'canceled');
    SQL

    # Adiciona o novo constraint com as categorias corretas
    add_check_constraint :subscription_statuses,
                        "category IN ('pending', 'active', 'inactive', 'suspended', 'canceled')",
                        name: "subscription_statuses_category_valid"
  end

  def down
    # Remove o novo constraint
    remove_check_constraint :subscription_statuses, name: "subscription_statuses_category_valid"

    # Restaura o constraint antigo
    add_check_constraint :subscription_statuses,
                        "category IN ('active', 'inactive', 'suspended')",
                        name: "subscription_statuses_category_valid"
  end
end
