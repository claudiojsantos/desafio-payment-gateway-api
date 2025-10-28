class TransactionType < ApplicationRecord
  include Statusable

  validates :direction, presence: true, category: { scope: :transaction_type_direction }

  scope :debit, -> { where(direction: "debit") }
  scope :credit, -> { where(direction: "credit") }

  def debit?
    direction == "debit"
  end

  def credit?
    direction == "credit"
  end
end
