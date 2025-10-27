class Invoice < ApplicationRecord
  include Tenantable
  include MetadataStorage
  include GatewaySyncable

  gateway_id_field :pagarme_charge_id

  belongs_to :customer
  belongs_to :subscription
  belongs_to :product
  belongs_to :consolidated_invoice, optional: true

  validates :external_id, presence: true
  validates :external_id, uniqueness: { scope: :tenant_id }
  validates :amount_cents, presence: true, money: { minimum: 100 }
  validates :status, presence: true, category: { scope: :invoice }
  validates :due_date, presence: true

  scope :for_subscription, ->(subscription) { where(subscription: subscription) }
  scope :for_customer, ->(customer) { where(customer: customer) }
  scope :for_product, ->(product) { where(product: product) }
  scope :for_billing_period, ->(period) { where(billing_period: period) }
  scope :draft, -> { where(status: "draft") }
  scope :pending, -> { where(status: "pending") }
  scope :paid, -> { where(status: "paid") }
  scope :overdue, -> { where(status: "overdue") }
  scope :canceled, -> { where(status: "canceled") }
  scope :consolidated, -> { where.not(consolidated_invoice_id: nil) }
  scope :not_consolidated, -> { where(consolidated_invoice_id: nil) }
  scope :due_soon, -> { where("due_date BETWEEN ? AND ?", Date.today, 7.days.from_now) }
  scope :past_due, -> { where("due_date < ?", Date.today).where.not(status: %w[paid canceled]) }

  def draft?
    status == "draft"
  end

  def pending?
    status == "pending"
  end

  def paid?
    status == "paid"
  end

  def overdue?
    status == "overdue"
  end

  def canceled?
    status == "canceled"
  end

  def consolidated?
    consolidated_invoice_id.present?
  end

  def past_due?
    due_date < Date.today && !paid? && !canceled?
  end

  def due_soon?
    due_date.between?(Date.today, 7.days.from_now.to_date)
  end
end
