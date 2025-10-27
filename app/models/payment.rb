class Payment < ApplicationRecord
  include Tenantable
  include MetadataStorage
  include GatewaySyncable

  gateway_id_field :gateway_charge_id

  belongs_to :customer
  belongs_to :payment_method
  belongs_to :product
  belongs_to :charge_type, optional: true

  validates :external_id, presence: true
  validates :external_id, uniqueness: { scope: [ :tenant_id, :product_id ] }
  validates :amount_cents, presence: true, money: { minimum: 100 }
  validates :currency, presence: true, inclusion: { in: %w[BRL USD EUR] }
  validates :status, presence: true, inclusion: { in: %w[created processing authorized paid failed refunded canceled] }
  validates :gateway_provider, presence: true, gateway_provider: true

  scope :one_time, -> { joins(:charge_type).merge(ChargeType.one_time) }
  scope :recurring, -> { joins(:charge_type).merge(ChargeType.recurring) }
  scope :installment, -> { joins(:charge_type).merge(ChargeType.installment) }
  scope :with_charge_type, -> { where.not(charge_type_id: nil) }
  scope :without_charge_type, -> { where(charge_type_id: nil) }

  delegate :one_time?, :recurring?, :installment?, :requires_subscription?,
           to: :charge_type, prefix: false, allow_nil: true

  def charge_type_name
    charge_type&.name || "Unknown"
  end

  def charge_type_category
    charge_type&.category
  end
end
