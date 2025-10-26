class Customer < ApplicationRecord
  include Tenantable
  include GatewaySyncable
  include BrazilianDocument
  include MetadataStorage
  include Normalizable

  has_many :payment_methods, dependent: :destroy
  has_many :payments, dependent: :restrict_with_error
  has_many :subscriptions, dependent: :restrict_with_error
  has_many :consolidated_invoices, dependent: :restrict_with_error

  gateway_id_field :gateway_customer_id
  normalizes_email :email
  normalizes_phone :phone
  normalizes_document :doc_number

  validates :external_ref, presence: true, uniqueness: { scope: :tenant_id }
  validates :email, presence: true, email: true
  validates :name, presence: true
  validates :doc_number, presence: true, document: true
  validates :gateway_provider, presence: true, gateway_provider: true
  validates :phone, phone: true, allow_blank: true

  scope :with_active_subscriptions, -> { joins(:subscriptions).where(subscriptions: { status: "active" }).distinct }
  scope :recent, -> { order(created_at: :desc) }

  scope :search, lambda { |query|
    where("name ILIKE :q OR email ILIKE :q OR doc_number ILIKE :q OR external_ref ILIKE :q",
          q: "%#{sanitize_sql_like(query)}%")
  }

  def active_subscriptions?
    subscriptions.where(status: "active").exists?
  end

  def default_payment_method
    payment_methods.find_by(default: true) || payment_methods.order(created_at: :desc).first
  end

  def has_payment_methods?
    payment_methods.exists?
  end

  def to_s
    "#{name} (#{email})"
  end
end
