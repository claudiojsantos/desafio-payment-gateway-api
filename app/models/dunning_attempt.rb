class DunningAttempt < ApplicationRecord
  include StatusCheckable

  status_values :pending, :processing, :completed, :failed, :canceled

  belongs_to :subscription
  belongs_to :invoice

  validates :attempt_no, presence: true, numericality: { greater_than: 0, only_integer: true }
  validates :attempt_no, uniqueness: { scope: [ :subscription_id, :invoice_id ] }
  validates :scheduled_for, presence: true
  validates :status, presence: true, inclusion: { in: %w[pending processing completed failed canceled] }

  scope :for_subscription, ->(subscription) { where(subscription: subscription) }
  scope :for_invoice, ->(invoice) { where(invoice: invoice) }
  scope :pending, -> { where(status: "pending") }
  scope :processing, -> { where(status: "processing") }
  scope :completed, -> { where(status: "completed") }
  scope :failed, -> { where(status: "failed") }
  scope :canceled, -> { where(status: "canceled") }
  scope :scheduled_between, ->(start_date, end_date) { where(scheduled_for: start_date..end_date) }
  scope :overdue, -> { where("scheduled_for < ?", Time.current).where(status: "pending") }
  scope :upcoming, -> { where("scheduled_for > ?", Time.current).where(status: "pending") }
  scope :by_attempt_order, -> { order(attempt_no: :asc) }

  def overdue?
    pending? && scheduled_for < Time.current
  end

  def upcoming?
    pending? && scheduled_for > Time.current
  end

  def finished?
    completed? || failed? || canceled?
  end
end
