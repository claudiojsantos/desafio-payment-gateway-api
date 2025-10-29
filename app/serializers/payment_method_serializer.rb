# frozen_string_literal: true

class PaymentMethodSerializer
  attr_reader :payment_method

  def initialize(payment_method)
    @payment_method = payment_method
  end

  def as_json(_options = {})
    {
      id: payment_method.id,
      customer_id: payment_method.customer_id,
      brand: payment_method.brand,
      last4: payment_method.last4,
      exp_month: format_month(payment_method.exp_month),
      exp_year: payment_method.exp_year,
      default: payment_method.default,
      gateway_provider: payment_method.gateway_provider,
      created_at: payment_method.created_at&.iso8601,
      updated_at: payment_method.updated_at&.iso8601
    }
  end

  private

  def format_month(month)
    return nil if month.nil?
    month.to_s.rjust(2, "0")
  end

  def self.collection(payment_methods)
    payment_methods.map { |pm| new(pm).as_json }
  end
end
