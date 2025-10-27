class FixSubscriptionStatusConstraint < ActiveRecord::Migration[8.0]
  def up
    # Remove o constraint antigo
    remove_check_constraint :subscriptions, name: "subscriptions_status_valid"

    # Atualiza os dados existentes para os novos status
    # past_due -> inactive (assinatura vencida = inativa)
    # expired -> canceled (assinatura expirada = cancelada)
    execute <<-SQL
      UPDATE subscriptions
      SET status = CASE
        WHEN status = 'past_due' THEN 'inactive'
        WHEN status = 'expired' THEN 'canceled'
        ELSE status
      END
      WHERE status IN ('past_due', 'expired');
    SQL

    # Adiciona o novo constraint com os status corretos
    add_check_constraint :subscriptions,
                        "status IN ('pending', 'active', 'inactive', 'suspended', 'canceled')",
                        name: "subscriptions_status_valid"
  end

  def down
    # Remove o novo constraint
    remove_check_constraint :subscriptions, name: "subscriptions_status_valid"

    # Nota: Não é possível reverter perfeitamente os dados
    # pois perdemos a informação se 'inactive' era 'past_due' ou 'canceled' era 'expired'
    # Mas mantemos a reversibilidade do constraint

    # Restaura o constraint antigo
    add_check_constraint :subscriptions,
                        "status IN ('pending', 'active', 'past_due', 'canceled', 'expired')",
                        name: "subscriptions_status_valid"
  end
end
