# frozen_string_literal: true

module Subscriptions
  class CancelService
    def call(subscription:, cancel_at_period_end: false, reason: nil)
      validation = validate_can_cancel(subscription)
      return validation if validation.failure?

      ActiveRecord::Base.transaction do
        if cancel_at_period_end
          subscription.metadata ||= {}
          subscription.metadata["cancel_at_period_end"] = true
          subscription.metadata["cancel_at"] = subscription.current_period_end.iso8601
          subscription.metadata["cancellation_reason"] = reason if reason.present?
          subscription.metadata["cancellation_requested_at"] = Time.current.iso8601
        else
          subscription.status = "canceled"
          subscription.metadata ||= {}
          subscription.metadata["canceled_at"] = Time.current.iso8601
          subscription.metadata["cancellation_reason"] = reason if reason.present?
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

    def validate_can_cancel(subscription)
      unless %w[pending active trialing past_due].include?(subscription.status)
        return Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "invalid_state",
            title: I18n.t("api.errors.validation.title"),
            detail: "Cannot cancel subscription in '#{subscription.status}' status"
          }
        )
      end

      Result.success(value: true)
    end

    def format_errors(errors)
      errors.messages.transform_values { |messages| messages.map(&:to_s) }
    end

    def handle_unexpected_error(error)
      Rails.logger.error(
        event: "subscriptions.cancel.unexpected_error",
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
