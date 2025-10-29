# frozen_string_literal: true

class SubscriptionSerializer
  attr_reader :subscription

  def initialize(subscription)
    @subscription = subscription
  end

  def as_json(_options = {})
    {
      id: subscription.id,
      external_id: subscription.external_id,
      customer_id: subscription.customer_id,
      plan_id: subscription.plan_id,
      status: subscription.status,
      gateway_provider: subscription.gateway_provider,
      gateway_subscription_id: subscription.gateway_subscription_id,
      current_period_start: subscription.current_period_start&.iso8601,
      current_period_end: subscription.current_period_end&.iso8601,
      metadata: subscription.metadata,
      created_at: subscription.created_at&.iso8601,
      updated_at: subscription.updated_at&.iso8601
    }
  end

  def self.collection(subscriptions)
    subscriptions.map { |subscription| new(subscription).as_json }
  end
end
