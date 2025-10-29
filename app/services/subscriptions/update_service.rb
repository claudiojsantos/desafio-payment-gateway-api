# frozen_string_literal: true

module Subscriptions
  class UpdateService
    def call(subscription:, params:)
      validation = validate_can_update(subscription)
      return validation if validation.failure?

      if params[:plan_id].present? && params[:plan_id] != subscription.plan_id
        plan_change_result = handle_plan_change(subscription, params[:plan_id])
        return plan_change_result if plan_change_result.failure?
      end

      if params[:metadata].present?
        subscription.metadata = subscription.metadata.merge(params[:metadata])
      end

      if subscription.save
        Result.success(value: subscription)
      else
        Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "validation",
            title: I18n.t("api.errors.validation.title"),
            detail: I18n.t("api.errors.validation.detail"),
            errors: format_errors(subscription.errors)
          }
        )
      end
    rescue StandardError => e
      handle_unexpected_error(e)
    end

    private

    def validate_can_update(subscription)
      unless %w[pending active trialing past_due].include?(subscription.status)
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "invalid_state",
            title: I18n.t("api.errors.validation.title"),
            detail: "Cannot update subscription in '#{subscription.status}' status"
          }
        )
      end

      Result.success(value: true)
    end

    def handle_plan_change(subscription, new_plan_id)
      new_plan = Plan.find_by(
        id: new_plan_id,
        tenant_id: subscription.tenant_id,
        product_id: subscription.product_id,
        active: true
      )

      unless new_plan
        return Result.failure(
          error: {
            status: :not_found,
            type: "not_found",
            title: I18n.t("api.errors.not_found.title"),
            detail: "New plan not found or inactive"
          }
        )
      end

      subscription.plan_id = new_plan.id

      subscription.current_period_end = calculate_period_end(
        subscription.current_period_start,
        new_plan
      )

      Result.success(value: true)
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

    def format_errors(errors)
      errors.messages.transform_values { |messages| messages.map(&:to_s) }
    end

    def handle_unexpected_error(error)
      Rails.logger.error(
        event: "subscriptions.update.unexpected_error",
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
