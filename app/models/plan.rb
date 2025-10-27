# frozen_string_literal: true

class Plan < ApplicationRecord
  include Tenantable
  include MetadataStorage
  include Versionable
  include IntervalQueries
  include PlanPricing

  belongs_to :product
  has_many :subscriptions, dependent: :restrict_with_error

  versionable_scope :tenant_id, :product_id, :code

  before_validation :normalize_interval

  validates :code, presence: true
  validates :code, uniqueness: { scope: [ :tenant_id, :product_id, :version ] }
  validates :amount_cents, presence: true, money: { minimum: 100 }
  validates :interval, presence: true, interval: true

  scope :by_product, ->(product) { where(product: product) }

  scope :search, lambda { |query|
    sanitized_query = sanitize_sql_like(query)
    where("code ILIKE :q OR metadata::text ILIKE :q", q: "%#{sanitized_query}%")
  }

  def to_s
    "#{code} - #{amount_formatted}/#{interval} (v#{version})"
  end

  def display_name
    "#{code.titleize} - #{amount_formatted}/#{interval_label}"
  end

  private

  def normalize_interval
    self.interval = interval&.downcase&.strip
  end
end
