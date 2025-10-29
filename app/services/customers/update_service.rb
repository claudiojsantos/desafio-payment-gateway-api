# frozen_string_literal: true

module Customers
  class UpdateService
    def call(customer:, params:)
      update_attributes = extract_updateable_attributes(params)

      if customer.update(update_attributes)
        Result.success(value: customer)
      else
        Result.failure(
          error: {
            status: :unprocessable_entity,
            type: "validation",
            title: I18n.t("api.errors.validation.title"),
            detail: I18n.t("api.errors.validation.detail"),
            errors: format_errors(customer.errors)
          }
        )
      end
    rescue ActiveRecord::RecordNotUnique => e
      handle_duplicate_error(e)
    rescue StandardError => e
      handle_unexpected_error(e)
    end

    private

    def format_errors(errors)
      errors.messages.transform_values { |messages| messages.map(&:to_s) }
    end

    def extract_updateable_attributes(params)
      {
        email: params[:email],
        name: params[:name],
        doc_number: params[:doc_number],
        phone: params[:phone],
        metadata: params[:metadata]
      }.compact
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
        event: "customers.update.unexpected_error",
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
