# frozen_string_literal: true

module Subscriptions
  class ReactivateService
    def call(subscription:)
      validation = validate_can_reactivate(subscription)
      return validation if validation.failure?

      pm_validation = validate_payment_method(subscription)
      return pm_validation if pm_validation.failure?

      ActiveRecord::Base.transaction do
        subscription.status = "active"

        subscription.metadata ||= {}
        subscription.metadata.delete("cancel_at_period_end")
        subscription.metadata.delete("cancel_at")
        subscription.metadata.delete("canceled_at")
        subscription.metadata.delete("cancellation_reason")
        subscription.metadata.delete("cancellation_requested_at")
        subscription.metadata["reactivated_at"] = Time.current.iso8601

        if subscription.current_period_end < Date.current
          subscription.current_period_start = Date.current
          subscription.current_period_end = calculate_period_end(
            Date.current,
            subscription.plan
          )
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
      end
    rescue StandardError => e
      handle_unexpected_error(e)
    end

    private

    def validate_can_reactivate(subscription)
      unless subscription.status == "canceled"
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "invalid_state",
            title: I18n.t("api.errors.validation.title"),
            detail: "Can only reactivate subscriptions in 'canceled' status. Current status: #{subscription.status}"
          }
        )
      end

      grace_period_days = 30
      canceled_at_str = subscription.metadata&.dig("canceled_at")
      if canceled_at_str
        canceled_at = Time.parse(canceled_at_str)
        if canceled_at < grace_period_days.days.ago
          return Result.failure(
            error: {
              status: :unprocessable_entity,
              type: "validation",
              title: I18n.t("api.errors.validation.title"),
              detail: "Cannot reactivate subscription canceled more than #{grace_period_days} days ago"
            }
          )
        end
      end

      Result.success(value: true)
    end

    def validate_payment_method(subscription)
      payment_method = PaymentMethod.find_by(
        customer_id: subscription.customer_id,
        tenant_id: subscription.tenant_id,
        default: true
      )

      unless payment_method
        return Result.failure(
          error: {
            status: :not_found,
            type: "not_found",
            title: I18n.t("api.errors.not_found.title"),
            detail: "Default payment method not found for customer"
          }
        )
      end

      if payment_method.exp_year && payment_method.exp_month
        expiry_date = Date.new(payment_method.exp_year, payment_method.exp_month, -1)
        if expiry_date < Date.current
          return Result.failure(
            error: {
              status: :unprocessable_entity,
              type: "validation",
              title: I18n.t("api.errors.validation.title"),
              detail: "Payment method has expired. Please update payment method before reactivating."
            }
          )
        end
      end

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
        event: "subscriptions.reactivate.unexpected_error",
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
