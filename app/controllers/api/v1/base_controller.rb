# frozen_string_literal: true

module Api
  module V1
    class BaseController < ApplicationController
      include ApiErrorHandling
      include ApiPagination
      include ApiVersioning

      ERROR_DOCS_BASE_URL = ApiConfig::ERROR_DOCS_BASE_URL
      DEFAULT_VERSION = ApiConfig::DEFAULT_VERSION

      api_version DEFAULT_VERSION
      skip_before_action :verify_authenticity_token
      before_action :set_default_format
      before_action :set_locale
      before_action :extract_context_headers

      private

      # Set default response format to JSON
      def set_default_format
        request.format = :json unless params[:format]
      end

      # Set locale from Accept-Language header
      # Supports: pt-BR, en (default)
      # Examples:
      #   Accept-Language: pt-BR -> :pt-BR
      #   Accept-Language: en-US -> :en
      #   Accept-Language: es    -> :en (fallback)
      def set_locale
        locale = extract_locale_from_header
        I18n.locale = locale if I18n.available_locales.include?(locale)
      end

      # Extract locale from Accept-Language header
      def extract_locale_from_header
        header = request.headers["Accept-Language"]
        return I18n.default_locale unless header.present?

        accepted = header.split(",").map do |lang|
          lang.split(";").first.strip.to_sym
        end

        exact_match = accepted.find { |l| I18n.available_locales.include?(l) }
        return exact_match if exact_match

        base_match = accepted.find do |l|
          base = l.to_s.split("-").first.to_sym
          I18n.available_locales.include?(base)
        end
        return base_match.to_s.split("-").first.to_sym if base_match

        I18n.default_locale
      end

      # Extract required context headers
      # X-Product-Code: PMS|RES|CHN (required for multi-tenancy)
      # X-Tenant-Id: tenant identifier (required for row-level tenancy)
      def extract_context_headers
        @product_code = request.headers["X-Product-Code"]
        @tenant_id = request.headers["X-Tenant-Id"]

        validate_context_headers
      end

      # Validate that required context headers are present
      def validate_context_headers
        missing_headers = []
        missing_headers << "X-Product-Code" unless @product_code.present?
        missing_headers << "X-Tenant-Id" unless @tenant_id.present?

        return if missing_headers.empty?

        render json: {
          type: "#{ERROR_DOCS_BASE_URL}/missing_headers",
          title: t("api.errors.missing_headers.title"),
          status: 400,
          detail: t("api.errors.missing_headers.detail", headers: missing_headers.join(", ")),
          instance: request.path,
          missing_headers: missing_headers
        }, status: :bad_request
      end

      # Validate that product code is valid
      def validate_product_code
        valid_codes = %w[PMS RES CHN]
        return if valid_codes.include?(@product_code)

        render json: {
          type: "#{ERROR_DOCS_BASE_URL}/invalid_product_code",
          title: t("api.errors.invalid_product_code.title"),
          status: 400,
          detail: t("api.errors.invalid_product_code.detail", codes: valid_codes.join(", ")),
          instance: request.path,
          valid_codes: valid_codes
        }, status: :bad_request
      end

      # Get current tenant ID from context
      def current_tenant_id
        @tenant_id
      end

      # Get current product code from context
      def current_product_code
        @product_code
      end

      # Get current product record
      def current_product
        @current_product ||= Product.find_by!(code: current_product_code)
      end

      # Scope query to current tenant and product
      def tenant_scope(base_scope)
        base_scope.where(tenant_id: current_tenant_id)
      end

      # Scope query to current product
      def product_scope(base_scope)
        base_scope.where(product: current_product)
      end

      # Scope query to both tenant and product
      def scoped(base_scope)
        product_scope(tenant_scope(base_scope))
      end

      # Render success response with data
      def render_success(data, status: :ok, serializer: nil, meta: {})
        response_body = if serializer
          { data: serializer.new(data).as_json }
        else
          { data: data }
        end

        response_body[:meta] = meta if meta.present?

        render json: response_body, status: status
      end

      # Render paginated success response
      def render_paginated(collection, serializer:, default_limit: 25, max_limit: 100)
        paginated = paginate(collection, default_limit: default_limit, max_limit: max_limit)

        render json: {
          data: paginated[:data].map { |item| serializer.new(item).as_json },
          pagination: paginated[:pagination]
        }, status: :ok
      end

      # Handle service result pattern
      # Expects Result object with success?/failure? methods
      def handle_result(result, success_status: :ok, serializer: nil)
        if result.success?
          data = result.value
          render_success(data, status: success_status, serializer: serializer)
        else
          error = result.error
          render_error(
            status: error[:status] || :unprocessable_entity,
            title: error[:title] || "Operation Failed",
            detail: error[:detail] || error[:message],
            type: error[:type] || "operation_error",
            errors: error[:errors]
          )
        end
      end

      # Log structured request
      def log_request(event:, **attributes)
        Rails.logger.info({
          event: event,
          tenant_id: current_tenant_id,
          product_code: current_product_code,
          request_id: request.request_id,
          path: request.path,
          method: request.method,
          **attributes
        }.to_json)
      end
    end
  end
end
