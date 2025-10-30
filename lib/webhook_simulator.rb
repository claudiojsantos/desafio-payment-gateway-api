# frozen_string_literal: true

require "net/http"
require "json"

# Simulates webhook events from payment gateways
# Used in async simulation mode to test webhook processing
# without requiring real gateway integration
#
# @example Simulate a charge.paid webhook
#   WebhookSimulator.simulate_charge_paid(
#     charge_id: "ch_sim_abc123",
#     amount_cents: 10000
#   )
#
# @example Simulate a subscription.created webhook
#   WebhookSimulator.simulate_subscription_created(
#     subscription_id: "sub_sim_xyz789",
#     customer_id: "cus_sim_123",
#     plan_id: "plan_basic"
#   )
class WebhookSimulator
  class WebhookError < StandardError; end

  # Simulates a charge.paid webhook (successful payment)
  # @param charge_id [String] Gateway charge ID
  # @param amount_cents [Integer] Amount in cents
  # @param metadata [Hash] Custom metadata
  # @return [Net::HTTPResponse]
  def self.simulate_charge_paid(charge_id:, amount_cents: 10000, metadata: {})
    payload = {
      id: SecureRandom.uuid,
      type: "charge.paid",
      created_at: Time.current.iso8601,
      data: {
        id: charge_id,
        status: "paid",
        amount: amount_cents,
        paid_at: Time.current.iso8601,
        metadata: metadata
      }
    }

    send_webhook(payload, gateway: "pagarme")
  end

  # Simulates a charge.authorized webhook (pre-authorization)
  # @param charge_id [String] Gateway charge ID
  # @param amount_cents [Integer] Amount in cents
  # @return [Net::HTTPResponse]
  def self.simulate_charge_authorized(charge_id:, amount_cents:)
    payload = {
      id: SecureRandom.uuid,
      type: "charge.authorized",
      created_at: Time.current.iso8601,
      data: {
        id: charge_id,
        status: "authorized",
        amount: amount_cents,
        authorized_at: Time.current.iso8601
      }
    }

    send_webhook(payload, gateway: "pagarme")
  end

  # Simulates a charge.failed webhook (payment failure)
  # @param charge_id [String] Gateway charge ID
  # @param amount_cents [Integer] Amount in cents
  # @param reason [String] Failure reason
  # @return [Net::HTTPResponse]
  def self.simulate_charge_failed(charge_id:, amount_cents: 10000, reason: "insufficient_funds")
    payload = {
      id: SecureRandom.uuid,
      type: "charge.failed",
      created_at: Time.current.iso8601,
      data: {
        id: charge_id,
        status: "failed",
        amount: amount_cents,
        last_transaction: {
          status: "failed",
          acquirer_return_code: "51",
          acquirer_message: reason
        }
      }
    }

    send_webhook(payload, gateway: "pagarme")
  end

  # Simulates a charge.refunded webhook (refund processed)
  # @param charge_id [String] Gateway charge ID
  # @param amount_cents [Integer] Refund amount in cents
  # @return [Net::HTTPResponse]
  def self.simulate_charge_refunded(charge_id:, amount_cents:)
    payload = {
      id: SecureRandom.uuid,
      type: "charge.refunded",
      created_at: Time.current.iso8601,
      data: {
        id: charge_id,
        status: "refunded",
        amount: amount_cents,
        refunded_amount: amount_cents,
        refunded_at: Time.current.iso8601
      }
    }

    send_webhook(payload, gateway: "pagarme")
  end

  # Simulates a subscription.created webhook
  # @param subscription_id [String] Gateway subscription ID
  # @param customer_id [String] Gateway customer ID
  # @param plan_id [String] Plan ID
  # @return [Net::HTTPResponse]
  def self.simulate_subscription_created(subscription_id:, customer_id:, plan_id:)
    payload = {
      id: SecureRandom.uuid,
      type: "subscription.created",
      created_at: Time.current.iso8601,
      data: {
        id: subscription_id,
        status: "active",
        customer: { id: customer_id },
        plan: { id: plan_id },
        current_period_start: Time.current.iso8601,
        current_period_end: (Time.current + 1.month).iso8601
      }
    }

    send_webhook(payload, gateway: "pagarme")
  end

  # Simulates a subscription.canceled webhook
  # @param subscription_id [String] Gateway subscription ID
  # @return [Net::HTTPResponse]
  def self.simulate_subscription_canceled(subscription_id:)
    payload = {
      id: SecureRandom.uuid,
      type: "subscription.canceled",
      created_at: Time.current.iso8601,
      data: {
        id: subscription_id,
        status: "canceled",
        canceled_at: Time.current.iso8601
      }
    }

    send_webhook(payload, gateway: "pagarme")
  end

  # Sends webhook to local webhook endpoint
  # @param payload [Hash] Webhook payload
  # @param gateway [String] Gateway name (pagarme, stripe, etc)
  # @return [Net::HTTPResponse]
  def self.send_webhook(payload, gateway: "pagarme")
    uri = build_webhook_uri(gateway)

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == "https"
    http.read_timeout = 10

    request = Net::HTTP::Post.new(uri.path)
    request["Content-Type"] = "application/json"
    request["X-Pagarme-Signature"] = generate_mock_signature(payload)
    request.body = payload.to_json

    response = http.request(request)

    log_webhook_sent(gateway, payload, response)

    response
  rescue StandardError => e
    Rails.logger.error(
      event: "webhook_simulator.send_failed",
      gateway: gateway,
      error: e.class.name,
      message: e.message
    )

    raise WebhookError, "Failed to send webhook: #{e.message}"
  end

  # Builds webhook URI based on environment
  # @param gateway [String] Gateway name
  # @return [URI] Webhook endpoint URI
  def self.build_webhook_uri(gateway)
    base_url = if Rails.env.test?
                 "http://localhost:3000"
    elsif ENV["WEBHOOK_BASE_URL"].present?
                 ENV["WEBHOOK_BASE_URL"]
    else
                 "http://localhost:3000"
    end

    URI("#{base_url}/webhooks/#{gateway}")
  end

  # Generates a mock signature for testing
  # In production, this would be replaced with real HMAC signature
  # @param payload [Hash] Webhook payload
  # @return [String] Mock signature header
  def self.generate_mock_signature(payload)
    timestamp = Time.current.to_i
    signature = Digest::SHA256.hexdigest("mock_secret_#{payload[:id]}")
    "t=#{timestamp},v1=#{signature}"
  end

  # Logs webhook send event
  # @param gateway [String] Gateway name
  # @param payload [Hash] Webhook payload
  # @param response [Net::HTTPResponse] HTTP response
  def self.log_webhook_sent(gateway, payload, response)
    Rails.logger.info(
      event: "webhook_simulator.sent",
      gateway: gateway,
      webhook_type: payload[:type],
      webhook_id: payload[:id],
      response_status: response.code,
      response_message: response.message
    )
  end
end
