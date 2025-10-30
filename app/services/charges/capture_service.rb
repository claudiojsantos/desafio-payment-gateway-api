# frozen_string_literal: true

module Charges
  class CaptureService
    def call(charge:, amount_cents: nil)
      validation = validate_can_capture(charge)
      return validation if validation.failure?

      capture_amount = amount_cents || charge.amount_cents

      if capture_amount > charge.amount_cents
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "validation",
            title: I18n.t("api.errors.validation.title"),
            detail: "Capture amount cannot exceed authorized amount"
          }
        )
      end

      simulate_gateway_capture(charge, capture_amount)

      Result.success(value: charge.reload)
    rescue StandardError => e
      handle_unexpected_error(e)
    end

    private

    def validate_can_capture(charge)
      unless charge.status == "authorized"
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "invalid_state",
            title: I18n.t("api.errors.validation.title"),
            detail: "Charge must be in 'authorized' status to capture. Current status: #{charge.status}"
          }
        )
      end

      Result.success(value: true)
    end

    # TODO: Replace with real gateway integration
    def simulate_gateway_capture(charge, amount_cents)
      if async_simulation_mode?
        # Async mode: enqueue webhook simulation job
        charge.update!(
          status: "processing",
          gateway_response: (charge.gateway_response || {}).merge(
            mode: "async",
            capture_requested: true,
            capture_amount: amount_cents
          )
        )

        # Enqueue job with delay
        delay = rand(2..5).seconds
        SimulateWebhookJob.set(wait: delay).perform_later(
          entity_type: "Payment",
          entity_id: charge.id,
          webhook_type: "charge.paid"
        )

        Rails.logger.info(
          event: "charges.capture.async",
          payment_id: charge.id,
          delay_seconds: delay.to_i
        )
      else
        # Sync mode (default): finalize immediately
        charge.update!(
          status: "paid",
          gateway_response: (charge.gateway_response || {}).merge(
            captured: true,
            captured_amount: amount_cents,
            captured_at: Time.current.iso8601,
            mode: "sync"
          )
        )

        Transaction.create!(
          tenant_id: charge.tenant_id,
          product_id: charge.product_id,
          payment_id: charge.id,
          transaction_type: TransactionType.find_by!(code: "capture"),
          amount_cents: amount_cents,
          status: "approved",
          gateway_transaction_id: "txn_cap_#{SecureRandom.hex(8)}",
          gateway_response: { simulated: true, type: "capture" }
        )
      end
    end

    def async_simulation_mode?
      ENV["GATEWAY_SIMULATION_MODE"] == "async"
    end

    def handle_unexpected_error(error)
      Rails.logger.error(
        event: "charges.capture.unexpected_error",
        error: error.class.name,
        message: error.message,
        backtrace: error.backtrace&.first(5)
      )

      Result.failure(
        error: {
          status: :internal_server_error,
          type: "server_error",
          title: I18n.t("api.errors.server_error.title"),
          detail: I18n.t("api.errors.server_error.detail")
        }
      )
    end
  end
end
