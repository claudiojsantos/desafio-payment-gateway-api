# Concern para compartilhar comportamento comum entre models de Status
# Usado por: PaymentStatus, SubscriptionStatus, InvoiceStatus, ChargeType, TransactionType
#
# Fornece:
# - Validações comuns (code, name)
# - Representação em string
module Statusable
  extend ActiveSupport::Concern

  included do
    validates :code, presence: true, uniqueness: true
    validates :name, presence: true
  end

  def to_s
    name
  end
end
