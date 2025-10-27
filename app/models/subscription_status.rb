class SubscriptionStatus < ApplicationRecord
  include Statusable
  include Categorizable

  validates :category, presence: true, category: true

  scope :pending, -> { where(category: "pending") }
  scope :active, -> { where(category: "active") }
  scope :inactive, -> { where(category: "inactive") }
  scope :suspended, -> { where(category: "suspended") }
  scope :canceled, -> { where(category: "canceled") }
  scope :billable, -> { where(billable: true) }
  scope :non_billable, -> { where(billable: false) }

  def pending?
    matches_category?(:pending)
  end

  def active?
    matches_category?(:active)
  end

  def inactive?
    matches_category?(:inactive)
  end

  def suspended?
    matches_category?(:suspended)
  end

  def canceled?
    matches_category?(:canceled)
  end

  def billable?
    billable
  end

  def non_billable?
    !billable
  end
end
