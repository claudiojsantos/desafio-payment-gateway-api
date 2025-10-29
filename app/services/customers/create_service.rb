# frozen_string_literal: true

module Customers
  class CreateService
    def call(tenant_id:, product:, params:)
      customer = build_customer(tenant_id: tenant_id, product: product, params: params)

      if customer.save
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

    def build_customer(tenant_id:, product:, params:)
      Customer.new(
        tenant_id: tenant_id,
        external_ref: params[:external_ref],
        email: params[:email],
        name: params[:name],
        doc_number: params[:doc_number],
        phone: params[:phone],
        gateway_provider: params[:gateway_provider] || "pagarme",
        metadata: params[:metadata] || {}
      )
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
        event: "customers.create.unexpected_error",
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
