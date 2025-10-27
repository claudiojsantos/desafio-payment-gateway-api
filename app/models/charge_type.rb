class ChargeType < ApplicationRecord
  include Statusable
  include Categorizable

  has_many :payments

  validates :category, presence: true, category: true

  scope :one_time, -> { where(category: "one_time") }
  scope :recurring, -> { where(category: "recurring") }
  scope :installment, -> { where(category: "installment") }

  def one_time?
    matches_category?(:one_time)
  end

  def recurring?
    matches_category?(:recurring)
  end

  def installment?
    matches_category?(:installment)
  end

  def requires_subscription?
    requires_subscription
  end
end
