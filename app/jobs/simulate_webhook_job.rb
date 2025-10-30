# frozen_string_literal: true

# Background job that simulates webhook events from payment gateways
# Used in async simulation mode to mimic real gateway behavior
#
# This job is automatically enqueued when GATEWAY_SIMULATION_MODE=async
# and provides realistic latency simulation (2-5 seconds)
#
# @example Usage (automatic via services)
#   SimulateWebhookJob.set(wait: 3.seconds).perform_later(
#     entity_type: "Payment",
#     entity_id: 123,
#     webhook_type: "charge.paid"
#   )
class SimulateWebhookJob < ApplicationJob
  queue_as :default

  # Simulates a webhook event for a given entity
  # @param entity_type [String] Type of entity (Payment, Subscription)
  # @param entity_id [Integer] Entity ID
  # @param webhook_type [String] Type of webhook event
  # @param options [Hash] Additional options (amount_cents, reason, etc)
  def perform(entity_type:, entity_id:, webhook_type:, options: {})
    Rails.logger.info(
      event: "simulate_webhook_job.started",
      entity_type: entity_type,
      entity_id: entity_id,
      webhook_type: webhook_type
    )

    case entity_type
    when "Payment"
      simulate_payment_webhook(entity_id, webhook_type, options)
    when "Subscription"
      simulate_subscription_webhook(entity_id, webhook_type, options)
    else
      raise ArgumentError, "Unknown entity_type: #{entity_type}"
    end

    Rails.logger.info(
      event: "simulate_webhook_job.completed",
      entity_type: entity_type,
      entity_id: entity_id,
      webhook_type: webhook_type
    )
  rescue StandardError => e
    Rails.logger.error(
      event: "simulate_webhook_job.failed",
      entity_type: entity_type,
      entity_id: entity_id,
      webhook_type: webhook_type,
      error: e.class.name,
      message: e.message,
      backtrace: e.backtrace&.first(5)
    )

    raise e
  end

  private

  # Simulates a payment-related webhook
  # @param payment_id [Integer] Payment ID
  # @param webhook_type [String] Webhook type
  # @param options [Hash] Additional options
  def simulate_payment_webhook(payment_id, webhook_type, options)
    payment = Payment.find(payment_id)

    case webhook_type
    when "charge.paid"
      WebhookSimulator.simulate_charge_paid(
        charge_id: payment.gateway_charge_id,
        amount_cents: payment.amount_cents,
        metadata: payment.metadata
      )

    when "charge.authorized"
      WebhookSimulator.simulate_charge_authorized(
        charge_id: payment.gateway_charge_id,
        amount_cents: payment.amount_cents
      )

    when "charge.failed"
      WebhookSimulator.simulate_charge_failed(
        charge_id: payment.gateway_charge_id,
        amount_cents: payment.amount_cents,
        reason: options[:reason] || "insufficient_funds"
      )

    when "charge.refunded"
      WebhookSimulator.simulate_charge_refunded(
        charge_id: payment.gateway_charge_id,
        amount_cents: options[:amount_cents] || payment.amount_cents
      )

    else
      raise ArgumentError, "Unknown payment webhook_type: #{webhook_type}"
    end
  end

  # Simulates a subscription-related webhook
  # @param subscription_id [Integer] Subscription ID
  # @param webhook_type [String] Webhook type
  # @param options [Hash] Additional options
  def simulate_subscription_webhook(subscription_id, webhook_type, options)
    subscription = Subscription.find(subscription_id)

    case webhook_type
    when "subscription.created"
      WebhookSimulator.simulate_subscription_created(
        subscription_id: subscription.gateway_subscription_id,
        customer_id: subscription.customer.gateway_customer_id,
        plan_id: subscription.plan.code
      )

    when "subscription.canceled"
      WebhookSimulator.simulate_subscription_canceled(
        subscription_id: subscription.gateway_subscription_id
      )

    else
      raise ArgumentError, "Unknown subscription webhook_type: #{webhook_type}"
    end
  end
end
