# frozen_string_literal: true

# Concern for handling API errors with RFC 7807 Problem Details format
# Provides standardized error responses across all API endpoints
#
# Usage:
#   class Api::BaseController < ApplicationController
#     include ApiErrorHandling
#   end
#
# Error format (RFC 7807):
#   {
#     "type": "https://docs.cadatech.dev/errors/validation",
#     "title": "Validation Error",
#     "status": 422,
#     "detail": "One or more fields failed validation",
#     "instance": "/v1/charges",
#     "errors": {
#       "amount": ["must be greater than 0"],
#       "customer.email": ["is invalid"]
#     }
#   }
module ApiErrorHandling
  extend ActiveSupport::Concern

  ERROR_DOCS_BASE_URL = ApiConfig::ERROR_DOCS_BASE_URL

  included do
    rescue_from StandardError, with: :handle_standard_error
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :handle_validation_error
    rescue_from ActiveRecord::RecordNotUnique, with: :handle_duplicate_error
    rescue_from ActionController::ParameterMissing, with: :handle_parameter_missing
  end

  private

  # Handle generic standard errors
  def handle_standard_error(exception)
    Rails.logger.error({
      event: "unhandled_exception",
      exception: exception.class.name,
      message: exception.message,
      backtrace: exception.backtrace&.first(5),
      request_id: request.request_id,
      path: request.path
    }.to_json)

    render_error(
      status: :internal_server_error,
      title: I18n.t("api.errors.server_error.title"),
      detail: I18n.t("api.errors.server_error.detail"),
      type: "server_error"
    )
  end

  # Handle 404 Not Found
  def handle_not_found(exception)
    model_name = extract_model_name(exception.message)

    render_error(
      status: :not_found,
      title: I18n.t("api.errors.not_found.title"),
      detail: I18n.t("api.errors.not_found.detail", resource: model_name),
      type: "not_found"
    )
  end

  # Handle 422 Validation Errors
  def handle_validation_error(exception)
    errors = format_validation_errors(exception.record.errors)

    render_error(
      status: :unprocessable_entity,
      title: I18n.t("api.errors.validation.title"),
      detail: I18n.t("api.errors.validation.detail"),
      type: "validation",
      errors: errors
    )
  end

  # Handle 409 Duplicate/Conflict
  def handle_duplicate_error(exception)
    render_error(
      status: :conflict,
      title: I18n.t("api.errors.duplicate.title"),
      detail: I18n.t("api.errors.duplicate.detail"),
      type: "duplicate"
    )
  end

  # Handle 400 Missing Parameters
  def handle_parameter_missing(exception)
    render_error(
      status: :bad_request,
      title: I18n.t("api.errors.missing_parameter.title"),
      detail: I18n.t("api.errors.missing_parameter.detail", param: exception.param),
      type: "missing_parameter"
    )
  end

  # Render RFC 7807 formatted error
  def render_error(status:, title:, detail:, type:, errors: nil)
    status_code = Rack::Utils.status_code(status)

    response = {
      type: "#{ERROR_DOCS_BASE_URL}/#{type}",
      title: title,
      status: status_code,
      detail: detail,
      instance: request.path
    }

    response[:errors] = errors if errors.present?

    render json: response, status: status
  end

  # Format ActiveRecord errors into nested hash
  def format_validation_errors(errors)
    errors.messages.transform_values do |messages|
      messages.map(&:to_s)
    end
  end

  # Extract model name from ActiveRecord::RecordNotFound exception message
  # @param message [String] Exception message
  # @return [String] Model name or generic "Resource"
  #
  # Examples:
  #   "Couldn't find PaymentMethod with 'id'=4" => "PaymentMethod"
  #   "Couldn't find Customer with [WHERE \"payment_methods\".\"deleted_at\" IS NULL AND \"payment_methods\".\"tenant_id\" = $1]" => "Customer"
  def extract_model_name(message)
    # Match pattern: "Couldn't find ModelName"
    match = message.match(/Couldn't find (\w+)/)
    match ? match[1] : "Resource"
  end
end
