# frozen_string_literal: true

class WebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token
  before_action :parse_payload

  # POST /webhooks/pagarme
  def pagarme
    process_webhook(gateway: "pagarme")
  end

  # POST /webhooks/stripe
  def stripe
    process_webhook(gateway: "stripe")
  end

  # POST /webhooks/adyen
  def adyen
    process_webhook(gateway: "adyen")
  end

  # POST /webhooks/mercadopago
  def mercadopago
    process_webhook(gateway: "mercadopago")
  end

  private

  def parse_payload
    @raw_payload = request.raw_post
    @payload = JSON.parse(@raw_payload)
  rescue JSON::ParserError => e
    Rails.logger.error(
      event: "webhook.invalid_json",
      error: e.message,
      body: @raw_payload
    )

    render json: { error: "Invalid JSON" }, status: :bad_request
  end

  def process_webhook(gateway:)
    webhook_type = @payload["type"]

    Rails.logger.info(
      event: "webhook.received",
      gateway: gateway,
      webhook_type: webhook_type,
      webhook_id: @payload["id"]
    )

    case webhook_type
    when "charge.paid", "charge.authorized", "charge.failed", "charge.refunded"
      handle_charge_webhook
    when "subscription.created", "subscription.canceled"
      handle_subscription_webhook
    else
      Rails.logger.warn(
        event: "webhook.unknown_type",
        gateway: gateway,
        webhook_type: webhook_type
      )
    end

    head :ok
  rescue StandardError => e
    Rails.logger.error(
      event: "webhook.processing_error",
      gateway: gateway,
      error: e.class.name,
      message: e.message,
      backtrace: e.backtrace&.first(5)
    )

    head :ok
  end

  def handle_charge_webhook
    charge_id = @payload.dig("data", "id")
    return unless charge_id

    payment = Payment.find_by(gateway_charge_id: charge_id)
    unless payment
      Rails.logger.warn(
        event: "webhook.payment_not_found",
        charge_id: charge_id
      )
      return
    end

    new_status = map_webhook_status(@payload["type"])

    payment.update!(
      status: new_status,
      gateway_response: @payload["data"]
    )

    create_transaction_record(payment, @payload["type"])

    Rails.logger.info(
      event: "webhook.payment_updated",
      payment_id: payment.id,
      old_status: payment.status_was,
      new_status: new_status
    )
  end

  def handle_subscription_webhook
    subscription_id = @payload.dig("data", "id")
    return unless subscription_id

    subscription = Subscription.find_by(gateway_subscription_id: subscription_id)
    unless subscription
      Rails.logger.warn(
        event: "webhook.subscription_not_found",
        subscription_id: subscription_id
      )
      return
    end

    new_status = case @payload["type"]
    when "subscription.created" then "active"
    when "subscription.canceled" then "canceled"
    else subscription.status
    end

    subscription.update!(
      status: new_status,
      gateway_response: @payload["data"]
    )

    Rails.logger.info(
      event: "webhook.subscription_updated",
      subscription_id: subscription.id,
      old_status: subscription.status_was,
      new_status: new_status
    )
  end

  def map_webhook_status(webhook_type)
    case webhook_type
    when "charge.paid" then "paid"
    when "charge.authorized" then "authorized"
    when "charge.failed" then "failed"
    when "charge.refunded" then "refunded"
    else "processing"
    end
  end

  def create_transaction_record(payment, webhook_type)
    transaction_type = case webhook_type
    when "charge.paid" then "capture"
    when "charge.authorized" then "auth"
    when "charge.refunded" then "refund"
    else "other"
    end

    Transaction.create!(
      tenant_id: payment.tenant_id,
      product_id: payment.product_id,
      payment_id: payment.id,
      kind: transaction_type,
      status: "approved",
      amount_cents: payment.amount_cents,
      gateway_transaction_id: "txn_sim_#{SecureRandom.hex(8)}",
      raw: @payload
    )
  rescue StandardError => e
    Rails.logger.error(
      event: "webhook.transaction_creation_failed",
      payment_id: payment.id,
      error: e.message
    )
  end
end
