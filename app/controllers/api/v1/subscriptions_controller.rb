# frozen_string_literal: true

module Api
  module V1
    class SubscriptionsController < BaseController
      include Idempotent

      # GET /api/v1/subscriptions
      # Query params: cursor, limit, customer_id (optional filter), status (optional filter)
      def index
        subscriptions = scoped(Subscription).order(created_at: :desc)

        subscriptions = subscriptions.where(customer_id: params[:customer_id]) if params[:customer_id].present?
        subscriptions = subscriptions.where(status: params[:status]) if params[:status].present?

        render_paginated(subscriptions, serializer: SubscriptionSerializer)
      end

      # GET /api/v1/subscriptions/:id
      def show
        subscription = find_subscription
        render_success(subscription, serializer: SubscriptionSerializer)
      end

      # POST /api/v1/subscriptions
      # Headers: Idempotency-Key (required)
      def create
        ensure_idempotent do
          result = Subscriptions::CreateService.new.call(
            tenant_id: current_tenant_id,
            product: current_product,
            params: subscription_params
          )

          handle_result(result, success_status: :created, serializer: SubscriptionSerializer)
        end
      end

      # PATCH /api/v1/subscriptions/:id
      # Headers: Idempotency-Key (required)
      def update
        ensure_idempotent do
          subscription = find_subscription
          result = Subscriptions::UpdateService.new.call(
            subscription: subscription,
            params: update_params
          )

          handle_result(result, serializer: SubscriptionSerializer)
        end
      end

      # POST /api/v1/subscriptions/:id/cancel
      # Headers: Idempotency-Key (required)
      def cancel
        ensure_idempotent do
          subscription = find_subscription
          result = Subscriptions::CancelService.new.call(
            subscription: subscription,
            cancel_at_period_end: cancel_params[:cancel_at_period_end],
            reason: cancel_params[:reason]
          )

          handle_result(result, serializer: SubscriptionSerializer)
        end
      end

      # POST /api/v1/subscriptions/:id/reactivate
      # Headers: Idempotency-Key (required)
      def reactivate
        ensure_idempotent do
          subscription = find_subscription
          result = Subscriptions::ReactivateService.new.call(subscription: subscription)
          handle_result(result, serializer: SubscriptionSerializer)
        end
      end

      private

      def find_subscription
        @find_subscription ||= scoped(Subscription).find(params[:id])
      end

      def subscription_params
        params.require(:subscription).permit(
          :external_id,
          :customer_id,
          :plan_id,
          :start_date,
          :gateway_provider,
          metadata: {}
        )
      end

      def update_params
        params.require(:subscription).permit(
          :plan_id,
          metadata: {}
        )
      end

      def cancel_params
        params.permit(:cancel_at_period_end, :reason)
      end
    end
  end
end
