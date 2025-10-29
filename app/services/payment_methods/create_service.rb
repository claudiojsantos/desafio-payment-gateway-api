# frozen_string_literal: true

module PaymentMethods
  class CreateService
    def call(tenant_id:, product:, params:)
      customer = find_customer(tenant_id: tenant_id, product: product, customer_id: params[:customer_id])
      return customer if customer.failure?

      payment_method = build_payment_method(
        tenant_id: tenant_id,
        product: product,
        customer: customer.value,
        params: params
      )

      ActiveRecord::Base.transaction do
        unset_other_defaults(customer: customer.value) if params[:default]

        if payment_method.save
          Result.success(value: payment_method)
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
      end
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

    def build_payment_method(tenant_id:, product:, customer:, params:)
      PaymentMethod.new(
        tenant_id: tenant_id,
        customer_id: customer.id,
        gateway_token: params[:gateway_token],
        gateway_provider: params[:gateway_provider] || "pagarme",
        brand: params[:brand],
        last4: params[:last4],
        exp_month: params[:exp_month],
        exp_year: params[:exp_year],
        default: params[:default] || false
      )
    end

    def unset_other_defaults(customer:)
      PaymentMethod.where(customer_id: customer.id, default: true)
                   .update_all(default: false)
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
        event: "payment_methods.create.unexpected_error",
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
