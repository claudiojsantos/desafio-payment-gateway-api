# frozen_string_literal: true

module Api
  module V1
    class PaymentMethodsController < BaseController
      include Idempotent

      # GET /api/v1/payment_methods
      # Query params: cursor, limit, customer_id (optional filter)
      def index
        payment_methods = tenant_scope(PaymentMethod).order(created_at: :desc)

        if params[:customer_id].present?
          payment_methods = payment_methods.where(customer_id: params[:customer_id])
        end

        render_paginated(payment_methods, serializer: PaymentMethodSerializer)
      end

      # GET /api/v1/payment_methods/:id
      def show
        payment_method = find_payment_method
        render_success(payment_method, serializer: PaymentMethodSerializer)
      end

      # POST /api/v1/payment_methods
      # Headers: Idempotency-Key (required)
      def create
        ensure_idempotent do
          result = PaymentMethods::CreateService.new.call(
            tenant_id: current_tenant_id,
            product: current_product,
            params: normalize_payment_method_params
          )

          handle_result(result, success_status: :created, serializer: PaymentMethodSerializer)
        end
      end

      # DELETE /api/v1/payment_methods/:id
      def destroy
        payment_method = find_payment_method
        result = PaymentMethods::DestroyService.new.call(payment_method: payment_method)
        handle_result(result, success_status: :no_content, serializer: nil)
      end

      private

      def find_payment_method
        @find_payment_method ||= tenant_scope(PaymentMethod).find(params[:id])
      end

      def payment_method_params
        params.require(:payment_method).permit(
          :customer_id,
          :gateway_token,
          :brand,
          :last4,
          :exp_month,
          :exp_year,
          :default,
          :gateway_provider
        )
      end

      def normalize_payment_method_params
        normalized = payment_method_params.to_h.symbolize_keys

        if normalized[:exp_month].present?
          normalized[:exp_month] = normalized[:exp_month].to_i
        end

        if normalized[:exp_year].present?
          normalized[:exp_year] = normalized[:exp_year].to_i
        end

        normalized
      end
    end
  end
end
