class PaymentStatus < ApplicationRecord
  include Statusable
  include Categorizable

  validates :category, presence: true, category: true

  scope :pending, -> { where(category: "pending") }
  scope :success, -> { where(category: "success") }
  scope :failed, -> { where(category: "failed") }
  scope :reversed, -> { where(category: "reversed") }
  scope :final_states, -> { where(final_state: true) }
  scope :transitional_states, -> { where(final_state: false) }

  def pending?
    matches_category?(:pending)
  end

  def success?
    matches_category?(:success)
  end

  def failed?
    matches_category?(:failed)
  end

  def reversed?
    matches_category?(:reversed)
  end

  def final?
    final_state
  end

  def transitional?
    !final_state
  end
end
