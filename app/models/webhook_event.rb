class WebhookEvent < ApplicationRecord
  include Tenantable

  belongs_to :product

  validates :kind, presence: true
  validates :idempotency_key, presence: true
  validates :idempotency_key, uniqueness: { scope: [ :tenant_id, :product_id ] }
  validates :payload, presence: true
  validates :signature, presence: true

  scope :for_product, ->(product) { where(product: product) }
  scope :by_kind, ->(kind) { where(kind: kind) }
  scope :processed, -> { where.not(processed_at: nil) }
  scope :unprocessed, -> { where(processed_at: nil) }
  scope :recent, -> { order(created_at: :desc) }

  def processed?
    processed_at.present?
  end

  def unprocessed?
    !processed?
  end

  def mark_as_processed!
    update!(processed_at: Time.current)
  end

  def event_data
    payload&.deep_symbolize_keys
  end
end
