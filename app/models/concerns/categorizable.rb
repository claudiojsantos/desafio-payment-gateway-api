# Concern para models que possuem o atributo 'category'
# Usado por: ChargeType, PaymentStatus, InvoiceStatus, SubscriptionStatus
#
# Fornece:
# - Método para comparar categoria
module Categorizable
  extend ActiveSupport::Concern

  def matches_category?(cat)
    category == cat.to_s
  end
end
