class InvoiceStatus < ApplicationRecord
  include Statusable
  include Categorizable

  validates :category, presence: true, category: true

  scope :open, -> { where(category: "open") }
  scope :closed, -> { where(category: "closed") }
  scope :canceled, -> { where(category: "canceled") }
  scope :payable, -> { where(payable: true) }
  scope :non_payable, -> { where(payable: false) }

  def open?
    matches_category?(:open)
  end

  def closed?
    matches_category?(:closed)
  end

  def canceled?
    matches_category?(:canceled)
  end

  def payable?
    payable
  end

  def non_payable?
    !payable
  end
end
