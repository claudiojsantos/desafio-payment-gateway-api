class Subscription < ApplicationRecord
  include Tenantable
  include MetadataStorage
  include GatewaySyncable

  gateway_id_field :gateway_subscription_id

  belongs_to :customer
  belongs_to :plan
  belongs_to :product
  has_many :invoices, dependent: :restrict_with_error

  validates :external_id, presence: true
  validates :external_id, uniqueness: { scope: [ :tenant_id, :product_id ] }
  validates :status, presence: true, category: { scope: :subscription }
  validates :gateway_provider, presence: true, gateway_provider: true
  validates :current_period_start, presence: true
  validates :current_period_end, presence: true
  validate :current_period_end_after_start

  scope :for_customer, ->(customer) { where(customer: customer) }
  scope :for_plan, ->(plan) { where(plan: plan) }
  scope :for_product, ->(product) { where(product: product) }
  scope :pending, -> { where(status: "pending") }
  scope :active, -> { where(status: "active") }
  scope :inactive, -> { where(status: "inactive") }
  scope :suspended, -> { where(status: "suspended") }
  scope :canceled, -> { where(status: "canceled") }
  scope :by_gateway, ->(provider) { where(gateway_provider: provider) }
  scope :in_current_period, -> { where("current_period_start <= ? AND current_period_end >= ?", Time.current, Time.current) }
  scope :period_ending_soon, -> { where("current_period_end BETWEEN ? AND ?", Time.current, 7.days.from_now) }

  def pending?
    status == "pending"
  end

  def active?
    status == "active"
  end

  def inactive?
    status == "inactive"
  end

  def suspended?
    status == "suspended"
  end

  def canceled?
    status == "canceled"
  end

  def in_current_period?
    current_period_start <= Time.current && current_period_end >= Time.current
  end

  def period_ending_soon?
    current_period_end.between?(Time.current, 7.days.from_now)
  end

  def days_until_renewal
    return nil if current_period_end.nil?
    ((current_period_end.to_date - Date.today).to_i).clamp(0, Float::INFINITY)
  end

  private

  def current_period_end_after_start
    return if current_period_end.blank? || current_period_start.blank?

    if current_period_end <= current_period_start
      errors.add(:current_period_end, "must be after current period start")
    end
  end
end
