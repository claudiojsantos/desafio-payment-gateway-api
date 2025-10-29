# frozen_string_literal: true

module Api
  module V1
    class ChargesController < BaseController
      include Idempotent

      # GET /api/v1/charges
      # Query params: cursor, limit, customer_id (optional filter), status (optional filter)
      def index
        charges = scoped(Payment).where(charge_type_id: charge_type_one_time_id).order(created_at: :desc)

        charges = charges.where(customer_id: params[:customer_id]) if params[:customer_id].present?
        charges = charges.where(status: params[:status]) if params[:status].present?

        render_paginated(charges, serializer: ChargeSerializer)
      end

      # GET /api/v1/charges/:id
      def show
        charge = find_charge

        render_success(charge, serializer: ChargeSerializer)
      end

      # POST /api/v1/charges
      # Headers: Idempotency-Key (required)
      def create
        ensure_idempotent do
          result = Charges::CreateService.new.call(
            tenant_id: current_tenant_id,
            product: current_product,
            params: charge_params
          )

          handle_result(result, success_status: :created, serializer: ChargeSerializer)
        end
      end

      # POST /api/v1/charges/:id/capture
      # Headers: Idempotency-Key (required)
      def capture
        ensure_idempotent do
          charge = find_charge

          result = Charges::CaptureService.new.call(
            charge: charge,
            amount_cents: capture_params[:amount_cents]
          )

          handle_result(result, serializer: ChargeSerializer)
        end
      end

      # POST /api/v1/charges/:id/refund
      # Headers: Idempotency-Key (required)
      def refund
        ensure_idempotent do
          charge = find_charge

          result = Charges::RefundService.new.call(
            charge: charge,
            amount_cents: refund_params[:amount_cents],
            reason: refund_params[:reason]
          )

          handle_result(result, serializer: ChargeSerializer)
        end
      end

      private

      def find_charge
        @find_charge ||= scoped(Payment).where(charge_type_id: charge_type_one_time_id).find(params[:id])
      end

      def charge_type_one_time_id
        @charge_type_one_time_id ||= ChargeType.find_by!(category: "one_time").id
      end

      def charge_params
        params.require(:charge).permit(
          :external_id,
          :customer_id,
          :payment_method_id,
          :amount_cents,
          :currency,
          :capture,
          :description,
          :gateway_provider,
          metadata: {}
        )
      end

      def capture_params
        params.permit(:amount_cents)
      end

      def refund_params
        params.permit(:amount_cents, :reason)
      end
    end
  end
end
