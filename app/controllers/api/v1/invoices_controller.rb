# frozen_string_literal: true

module Api
  module V1
    class InvoicesController < BaseController
      # GET /api/v1/invoices
      def index
        invoices = scoped(Invoice).order(created_at: :desc)

        invoices = apply_filters(invoices)

        render_paginated(invoices, serializer: InvoiceSerializer)
      end

      # GET /api/v1/invoices/:id
      def show
        invoice = find_invoice
        render_success(invoice, serializer: InvoiceSerializer)
      end

      private

      def find_invoice
        @find_invoice ||= scoped(Invoice).find(params[:id])
      end

      def apply_filters(scope)
        scope = scope.where(customer_id: params[:customer_id]) if params[:customer_id].present?
        scope = scope.where(subscription_id: params[:subscription_id]) if params[:subscription_id].present?
        scope = scope.where(status: params[:status]) if params[:status].present?

        if params[:date_from].present?
          scope = scope.where("due_date >= ?", Date.parse(params[:date_from]))
        end

        if params[:date_to].present?
          scope = scope.where("due_date <= ?", Date.parse(params[:date_to]))
        end

        scope
      rescue ArgumentError => e
        Rails.logger.warn(
          event: "invoices.index.invalid_date_filter",
          error: e.message,
          date_from: params[:date_from],
          date_to: params[:date_to]
        )
        scope
      end
    end
  end
end
