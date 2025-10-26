# frozen_string_literal: true

class Product < ApplicationRecord
  include MetadataStorage

  has_many :plans, dependent: :restrict_with_error
  has_many :payments, dependent: :restrict_with_error

  validates :code, presence: true, uniqueness: true
  validates :code, inclusion: { in: %w[PMS RES CHN], message: "must be PMS, RES, or CHN" }
  validates :name, presence: true
  validates :name, length: { minimum: 3, maximum: 100 }

  scope :active, -> { where(active: true) }
  scope :inactive, -> { where(active: false) }
  scope :by_code, ->(code) { where(code: code) }
  scope :search, lambda { |query|
    sanitized_query = sanitize_sql_like(query)
    where("name ILIKE :q OR description ILIKE :q OR code ILIKE :q", q: "%#{sanitized_query}%")
  }

  def self.pms
    find_by(code: "PMS")
  end

  def self.res
    find_by(code: "RES")
  end

  def self.chn
    find_by(code: "CHN")
  end

  def pms?
    code == "PMS"
  end

  def res?
    code == "RES"
  end

  def chn?
    code == "CHN"
  end

  def active?
    active == true
  end

  def inactive?
    !active?
  end

  def deactivate!
    update!(active: false)
  end

  def reactivate!
    update!(active: true)
  end

  def toggle_active!
    update!(active: !active)
  end

  def has_plans?
    plans.exists?
  end

  def active_plans_count
    plans.where(active: true).count
  end

  def can_be_deleted?
    !has_plans?
  end

  def to_s
    "#{code} - #{name}"
  end

  def product_type
    case code
    when "PMS" then "Payment Management System"
    when "RES" then "Reservation System"
    when "CHN" then "Channel Manager"
    else "Unknown"
    end
  end
end
