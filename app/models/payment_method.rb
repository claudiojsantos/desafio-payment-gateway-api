class PaymentMethod < ApplicationRecord
  include Tenantable
  include GatewaySyncable

  gateway_id_field :gateway_token

  belongs_to :customer

  validates :gateway_provider, presence: true, gateway_provider: true
  validates :last4, length: { is: 4 }, allow_blank: true
  validates :exp_month, inclusion: { in: 1..12 }, allow_blank: true
  validates :exp_year, numericality: { greater_than_or_equal_to: -> { Time.current.year } }, allow_blank: true

  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :deleted, -> { where.not(deleted_at: nil) }
  default_scope -> { not_deleted }

  scope :for_customer, ->(customer) { where(customer: customer) }
  scope :default_for_customer, -> { where(default: true) }
  scope :by_gateway, ->(provider) { where(gateway_provider: provider) }
  scope :active, -> { where("exp_year > ? OR (exp_year = ? AND exp_month >= ?)", Time.current.year, Time.current.year, Time.current.month) }
  scope :expired, -> { where("exp_year < ? OR (exp_year = ? AND exp_month < ?)", Time.current.year, Time.current.year, Time.current.month) }

  def expired?
    return false if exp_year.blank? || exp_month.blank?

    Date.new(exp_year, exp_month, -1) < Date.today
  end

  def active?
    !expired?
  end

  def masked_number
    return nil if last4.blank?

    "**** **** **** #{last4}"
  end

  def display_name
    return "Payment Method" if brand.blank? && last4.blank?

    [ brand&.titleize, masked_number ].compact.join(" ")
  end

  def soft_delete!
    update_column(:deleted_at, Time.current)
    update_column(:updated_at, Time.current)
    true
  end

  def restore!
    update!(deleted_at: nil)
  end

  def deleted?
    deleted_at.present?
  end
end
