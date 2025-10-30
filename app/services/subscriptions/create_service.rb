# frozen_string_literal: true

module Subscriptions
  class CreateService
    def call(tenant_id:, product:, params:)
      customer = find_customer(tenant_id: tenant_id, product: product, customer_id: params[:customer_id])
      return customer if customer.failure?

      plan = find_plan(tenant_id: tenant_id, product: product, plan_id: params[:plan_id])
      return plan if plan.failure?

      subscription = build_subscription(
        tenant_id: tenant_id,
        product: product,
        customer: customer.value,
        plan: plan.value,
        params: params
      )

      unless subscription.save
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "validation",
            title: I18n.t("api.errors.validation.title"),
            detail: I18n.t("api.errors.validation.detail"),
            errors: format_errors(subscription.errors)
          }
        )
      end

      simulate_gateway_subscription(subscription, plan.value)

      Result.success(value: subscription.reload)
    rescue ActiveRecord::RecordNotUnique => e
      handle_duplicate_error(e)
    rescue StandardError => e
      handle_unexpected_error(e)
    end

    private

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

    def find_plan(tenant_id:, product:, plan_id:)
      plan = Plan.find_by(
        id: plan_id,
        tenant_id: tenant_id,
        product_id: product.id,
        active: true
      )

      if plan
        Result.success(value: plan)
      else
        Result.failure(
          error: {
            status: :not_found,
            type: "not_found",
            title: I18n.t("api.errors.not_found.title"),
            detail: "Plan not found or inactive"
          }
        )
      end
    end

    def build_subscription(tenant_id:, product:, customer:, plan:, params:)
      start_date = params[:start_date]&.to_date || Date.current

      Subscription.new(
        tenant_id: tenant_id,
        product_id: product.id,
        external_id: params[:external_id],
        customer_id: customer.id,
        plan_id: plan.id,
        gateway_provider: params[:gateway_provider] || "pagarme",
        status: "pending",
        current_period_start: start_date,
        current_period_end: calculate_period_end(start_date, plan),
        metadata: params[:metadata] || {}
      )
    end

    def calculate_period_end(start_date, plan)
      case plan.interval
      when "monthly"
        start_date + 1.month
      when "yearly"
        start_date + 1.year
      when "weekly"
        start_date + 1.week
      when "daily"
        start_date + 1.day
      else
        start_date + 1.month
      end
    end

    def simulate_gateway_subscription(subscription, plan)
      gateway_subscription_id = "sub_sim_#{SecureRandom.hex(8)}"

      if async_simulation_mode?
        # Async mode: enqueue webhook simulation job
        subscription.update!(
          status: "pending",
          gateway_subscription_id: gateway_subscription_id
        )

        # Enqueue job with delay
        delay = rand(2..5).seconds
        SimulateWebhookJob.set(wait: delay).perform_later(
          entity_type: "Subscription",
          entity_id: subscription.id,
          webhook_type: "subscription.created"
        )

        Rails.logger.info(
          event: "subscriptions.simulate_gateway.async",
          subscription_id: subscription.id,
          delay_seconds: delay.to_i
        )
      else
        # Sync mode (default): finalize immediately
        subscription.update!(
          status: "active",
          gateway_subscription_id: gateway_subscription_id
        )

        Invoice.create!(
          tenant_id: subscription.tenant_id,
          product_id: subscription.product_id,
          external_id: "inv_#{subscription.external_id}_001",
          customer_id: subscription.customer_id,
          subscription_id: subscription.id,
          amount_cents: plan.amount_cents,
          status: "pending",
          due_date: subscription.current_period_start
        )
      end
    end

    def async_simulation_mode?
      ENV["GATEWAY_SIMULATION_MODE"] == "async"
    end

    def format_errors(errors)
      errors.messages.transform_values { |messages| messages.map(&:to_s) }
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
        event: "subscriptions.create.unexpected_error",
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
