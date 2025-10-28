class ConsolidatedInvoice < ApplicationRecord
  include Tenantable
  include MetadataStorage
  include GatewaySyncable
  include StatusCheckable

  gateway_id_field :pagarme_charge_id
  status_values :pending, :paid, :failed, :canceled, :void

  belongs_to :customer
  belongs_to :billable_context, polymorphic: true, optional: true
  has_many :consolidated_invoice_items, dependent: :destroy
  has_many :invoices, through: :consolidated_invoice_items

  validates :external_id, presence: true
  validates :external_id, uniqueness: { scope: :tenant_id }
  validates :total_amount_cents, presence: true, money: { minimum: 100 }
  validates :status, presence: true, inclusion: { in: %w[pending paid failed canceled void] }
  validates :due_date, presence: true

  scope :for_customer, ->(customer) { where(customer: customer) }
  scope :for_billing_period, ->(period) { where(billing_period: period) }
  scope :pending, -> { where(status: "pending") }
  scope :paid, -> { where(status: "paid") }
  scope :failed, -> { where(status: "failed") }
  scope :canceled, -> { where(status: "canceled") }
  scope :void, -> { where(status: "void") }
  scope :due_soon, -> { where("due_date BETWEEN ? AND ?", Date.today, 7.days.from_now) }
  scope :past_due, -> { where("due_date < ?", Date.today).where.not(status: %w[paid canceled void]) }

  def past_due?
    due_date < Date.today && !paid? && !canceled? && !void?
  end

  def due_soon?
    due_date.between?(Date.today, 7.days.from_now.to_date)
  end
end
