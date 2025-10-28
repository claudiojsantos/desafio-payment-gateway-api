class LedgerEntry < ApplicationRecord
  include Tenantable

  belongs_to :product
  belongs_to :source, polymorphic: true

  validates :amount_cents, presence: true, numericality: { greater_than: 0 }
  validates :fee_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :net_cents, presence: true
  validates :direction, presence: true, inclusion: { in: %w[debit credit] }
  validates :occurred_at, presence: true
  validate :net_cents_calculation

  scope :for_product, ->(product) { where(product: product) }
  scope :for_source, ->(source) { where(source: source) }
  scope :debit, -> { where(direction: "debit") }
  scope :credit, -> { where(direction: "credit") }
  scope :occurred_between, ->(start_date, end_date) { where(occurred_at: start_date..end_date) }
  scope :recent, -> { order(occurred_at: :desc) }

  def debit?
    direction == "debit"
  end

  def credit?
    direction == "credit"
  end

  def has_fee?
    fee_cents > 0
  end

  private

  def net_cents_calculation
    return unless amount_cents && fee_cents

    expected_net = amount_cents - fee_cents
    if net_cents != expected_net
      errors.add(:net_cents, "must equal amount_cents minus fee_cents (expected #{expected_net}, got #{net_cents})")
    end
  end
end
