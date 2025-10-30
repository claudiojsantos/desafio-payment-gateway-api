# frozen_string_literal: true

module Charges
  class CreateService
    def call(tenant_id:, product:, params:)
      customer = find_customer(tenant_id: tenant_id, product: product, customer_id: params[:customer_id])
      return customer if customer.failure?

      payment_method = find_payment_method(
        tenant_id: tenant_id,
        product: product,
        payment_method_id: params[:payment_method_id]
      )
      return payment_method if payment_method.failure?

      payment = build_payment(
        tenant_id: tenant_id,
        product: product,
        customer: customer.value,
        payment_method: payment_method.value,
        params: params
      )

      unless payment.save
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "validation",
            title: I18n.t("api.errors.validation.title"),
            detail: I18n.t("api.errors.validation.detail"),
            errors: format_errors(payment.errors)
          }
        )
      end

      simulate_gateway_processing(payment, params[:capture])

      Result.success(value: payment.reload)
    rescue ActiveRecord::RecordNotUnique => e
      handle_duplicate_error(e)
    rescue StandardError => e
      handle_unexpected_error(e)
    end

    private

    def format_errors(errors)
      errors.messages.transform_values { |messages| messages.map(&:to_s) }
    end

    def find_customer(tenant_id:, product:, customer_id:)
      customer = Customer.find_by(
        id: customer_id,
        tenant_id: tenant_id
      )

      if customer
        Result.success(value: customer)
      else
        Result.failure(
          error: {
            status: :not_found,
            type: "not_found",
            title: I18n.t("api.errors.not_found.title"),
            detail: I18n.t("api.errors.not_found.detail", resource: "Customer")
          }
        )
      end
    end

    def find_payment_method(tenant_id:, product:, payment_method_id:)
      payment_method = PaymentMethod.find_by(
        id: payment_method_id,
        tenant_id: tenant_id
      )

      if payment_method
        Result.success(value: payment_method)
      else
        Result.failure(
          error: {
            status: :not_found,
            type: "not_found",
            title: I18n.t("api.errors.not_found.title"),
            detail: I18n.t("api.errors.not_found.detail", resource: "PaymentMethod")
          }
        )
      end
    end

    def build_payment(tenant_id:, product:, customer:, payment_method:, params:)
      Payment.new(
        tenant_id: tenant_id,
        product_id: product.id,
        external_id: params[:external_id],
        customer_id: customer.id,
        payment_method_id: payment_method.id,
        charge_type: ChargeType.find_by!(category: "one_time"),
        amount_cents: params[:amount_cents],
        currency: params[:currency] || "BRL",
        gateway_provider: params[:gateway_provider] || payment_method.gateway_provider || "pagarme",
        status: "created",
        metadata: params[:metadata] || {}
      )
    end

    def simulate_gateway_processing(payment, capture)
      gateway_charge_id = "ch_sim_#{SecureRandom.hex(8)}"

      if async_simulation_mode?
        # Async mode: enqueue webhook simulation job
        payment.update!(
          status: "processing",
          gateway_charge_id: gateway_charge_id,
          gateway_response: { simulated: true, mode: "async", status: "processing" }
        )

        # Enqueue job with random delay (2-5 seconds) to simulate real gateway latency
        webhook_type = capture ? "charge.paid" : "charge.authorized"
        delay = rand(2..5).seconds

        SimulateWebhookJob.set(wait: delay).perform_later(
          entity_type: "Payment",
          entity_id: payment.id,
          webhook_type: webhook_type
        )

        Rails.logger.info(
          event: "charges.simulate_gateway.async",
          payment_id: payment.id,
          webhook_type: webhook_type,
          delay_seconds: delay.to_i
        )
      else
        # Sync mode (default): finalize immediately
        if capture
          payment.update!(
            status: "paid",
            gateway_charge_id: gateway_charge_id,
            gateway_response: { simulated: true, mode: "sync", status: "paid" }
          )
        else
          payment.update!(
            status: "authorized",
            gateway_charge_id: gateway_charge_id,
            gateway_response: { simulated: true, mode: "sync", status: "authorized" }
          )
        end
      end
    end

    def async_simulation_mode?
      ENV["GATEWAY_SIMULATION_MODE"] == "async"
    end

    def handle_duplicate_error(error)
      Result.failure(
        error: {
          status: :conflict,
          type: "duplicate",
          title: I18n.t("api.errors.duplicate.title"),
          detail: I18n.t("api.errors.duplicate.detail")
        }
      )
    end

    def handle_unexpected_error(error)
      Rails.logger.error(
        event: "charges.create.unexpected_error",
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
