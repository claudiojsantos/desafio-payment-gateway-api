# frozen_string_literal: true

module Api
  module V1
    class CustomersController < BaseController
      include Idempotent

      # GET /api/v1/customers
      # Query params: cursor, limit
      def index
        customers = tenant_scope(Customer).order(created_at: :desc)

        render_paginated(customers, serializer: CustomerSerializer)
      end

      # GET /api/v1/customers/:id
      def show
        customer = find_customer

        render_success(customer, serializer: CustomerSerializer)
      end

      # POST /api/v1/customers
      # Headers: Idempotency-Key (required)
      def create
        ensure_idempotent do
          result = Customers::CreateService.new.call(
            tenant_id: current_tenant_id,
            product: current_product,
            params: customer_params
          )

          handle_result(result, success_status: :created, serializer: CustomerSerializer)
        end
      end

      # PATCH/PUT /api/v1/customers/:id
      def update
        customer = find_customer

        result = Customers::UpdateService.new.call(
          customer: customer,
          params: customer_params
        )

        handle_result(result, serializer: CustomerSerializer)
      end

      private

      def find_customer
        @find_customer ||= tenant_scope(Customer).find(params[:id])
      end

      def customer_params
        params.require(:customer).permit(
          :external_ref,
          :email,
          :name,
          :doc_number,
          :phone,
          :gateway_provider,
          metadata: {}
        )
      end
    end
  end
end
