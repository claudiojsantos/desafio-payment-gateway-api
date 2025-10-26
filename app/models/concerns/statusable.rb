# Concern para compartilhar comportamento comum entre models de Status
# Usado por: PaymentStatus, SubscriptionStatus, InvoiceStatus, TransactionType
#
# Fornece:
# - Validações comuns (code, name)
# - Scopes úteis
# - Métodos de busca
# - Representação em string
module Statusable
  extend ActiveSupport::Concern

  included do
    validates :code, presence: true, uniqueness: true
    validates :name, presence: true

    scope :by_code, ->(code) { where(code: code) }
  end

  def to_s
    name
  end

  def matches_category?(cat)
    category == cat.to_s
  end

  class_methods do
    def find_by_code!(code)
      find_by!(code: code)
    end

    def find_by_code(code)
      find_by(code: code)
    end
  end
end
