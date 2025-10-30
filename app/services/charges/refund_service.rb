# frozen_string_literal: true

module Charges
  class RefundService
    def call(charge:, amount_cents: nil, reason: nil)
      validation = validate_can_refund(charge)
      return validation if validation.failure?

      refund_amount = amount_cents || charge.amount_cents

      already_refunded = calculate_refunded_amount(charge)

      if (already_refunded + refund_amount) > charge.amount_cents
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "validation",
            title: I18n.t("api.errors.validation.title"),
            detail: "Refund amount (#{refund_amount}) + already refunded (#{already_refunded}) exceeds paid amount (#{charge.amount_cents})"
          }
        )
      end

      simulate_gateway_refund(charge, refund_amount, already_refunded, reason)

      Result.success(value: charge.reload)
    rescue StandardError => e
      handle_unexpected_error(e)
    end

    private

    def validate_can_refund(charge)
      unless charge.status == "paid"
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "invalid_state",
            title: I18n.t("api.errors.validation.title"),
            detail: "Charge must be in 'paid' status to refund. Current status: #{charge.status}"
          }
        )
      end

      Result.success(value: true)
    end

    def calculate_refunded_amount(charge)
      Transaction.where(
        payment_id: charge.id,
        transaction_type: TransactionType.find_by(code: "refund"),
        status: "approved"
      ).sum(:amount_cents)
    end

    def simulate_gateway_refund(charge, refund_amount, already_refunded, reason)
      total_refunded = already_refunded + refund_amount

      new_status = if total_refunded >= charge.amount_cents
                     "refunded"
      else
                     "paid"
      end

      if async_simulation_mode?
        # Async mode: enqueue webhook simulation job
        charge.update!(
          status: "processing",
          gateway_response: (charge.gateway_response || {}).merge(
            mode: "async",
            refund_requested: true,
            refund_amount: refund_amount,
            refund_reason: reason
          )
        )

        # Enqueue job with delay
        delay = rand(2..5).seconds
        SimulateWebhookJob.set(wait: delay).perform_later(
          entity_type: "Payment",
          entity_id: charge.id,
          webhook_type: "charge.refunded",
          options: { amount_cents: refund_amount }
        )

        Rails.logger.info(
          event: "charges.refund.async",
          payment_id: charge.id,
          refund_amount: refund_amount,
          delay_seconds: delay.to_i
        )
      else
        # Sync mode (default): finalize immediately
        charge.update!(
          status: new_status,
          gateway_response: (charge.gateway_response || {}).merge(
            refunded: total_refunded >= charge.amount_cents,
            total_refunded_amount: total_refunded,
            refund_reason: reason,
            last_refund_at: Time.current.iso8601,
            mode: "sync"
          )
        )

        Transaction.create!(
          tenant_id: charge.tenant_id,
          product_id: charge.product_id,
          payment_id: charge.id,
          transaction_type: TransactionType.find_by!(code: "refund"),
          amount_cents: refund_amount,
          status: "approved",
          gateway_transaction_id: "txn_ref_#{SecureRandom.hex(8)}",
          gateway_response: {
            simulated: true,
            type: "refund",
            reason: reason
          },
          metadata: { reason: reason }.compact
        )
      end
    end

    def async_simulation_mode?
      ENV["GATEWAY_SIMULATION_MODE"] == "async"
    end

    def handle_unexpected_error(error)
      Rails.logger.error(
        event: "charges.refund.unexpected_error",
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
