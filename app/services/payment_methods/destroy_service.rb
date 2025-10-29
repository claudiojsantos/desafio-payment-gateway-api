# frozen_string_literal: true

module PaymentMethods
  class DestroyService
    def call(payment_method:)
      if payment_method.default? && has_active_subscriptions?(payment_method)
        alternative_payment_method = find_alternative_payment_method(payment_method)

        if alternative_payment_method.nil?
          return Result.failure(
            error: {
              status: :unprocessable_entity,
              type: "validation",
              title: I18n.t("api.errors.validation.title"),
              detail: I18n.t("api.errors.validation.detail"),
              errors: {
                payment_method: [
                  "cannot delete the only payment method with active subscriptions. " \
                  "Please add another payment method first."
                ]
              }
            }
          )
        end

        transfer_default_to!(alternative_payment_method)
      end

      if payment_method.soft_delete!
        Result.success(value: nil)
      else
        Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "validation",
            title: I18n.t("api.errors.validation.title"),
            detail: I18n.t("api.errors.validation.detail"),
            errors: format_errors(payment_method.errors)
          }
        )
      end
    rescue StandardError => e
      handle_unexpected_error(e)
    end

    private

    def format_errors(errors)
      errors.messages.transform_values { |messages| messages.map(&:to_s) }
    end

    def has_active_subscriptions?(payment_method)
      Subscription.exists?(
        customer_id: payment_method.customer_id,
        status: %w[pending active past_due]
      )
    end

    def find_alternative_payment_method(payment_method)
      PaymentMethod
        .where(customer_id: payment_method.customer_id)
        .where.not(id: payment_method.id)
        .where("exp_year > ? OR (exp_year = ? AND exp_month >= ?)",
               Time.current.year, Time.current.year, Time.current.month)
        .order(created_at: :desc)
        .first
    end

    def transfer_default_to!(new_default_payment_method)
      ActiveRecord::Base.transaction do
        new_default_payment_method.update!(default: true)
      end
    end

    def handle_unexpected_error(error)
      Rails.logger.error(
        event: "payment_methods.destroy.unexpected_error",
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
