# frozen_string_literal: true

# Concern for API versioning via Accept header
# Supports multiple gateway integrations by versioning the API
#
# Usage in controller:
#   class Api::V1::BaseController < ApplicationController
#     include ApiVersioning
#     api_version 1
#   end
#
# Request format:
#   Accept: application/vnd.cadatech.billing.v1+json
#
# This is critical for multi-gateway support as mentioned in the challenge:
# "Como versionaria e estruturaria rotas da API pensando em futuro acoplamento com outros gateways"
module ApiVersioning
  extend ActiveSupport::Concern

  # Use centralized configuration from initializer
  # Configured via ENV: API_VENDOR_PREFIX, API_ERROR_DOCS_BASE_URL
  VENDOR_PREFIX = ApiConfig::VENDOR_PREFIX
  SUPPORTED_VERSIONS = ApiConfig::SUPPORTED_VERSIONS
  ERROR_DOCS_BASE_URL = ApiConfig::ERROR_DOCS_BASE_URL

  included do
    before_action :validate_api_version
  end

  class_methods do
    # Define the API version for this controller
    # @param version [Integer] The API version number
    def api_version(version)
      @api_version = version
    end

    # Get the API version for this controller
    def get_api_version
      @api_version
    end
  end

  private

  # Validate that the Accept header contains a valid API version
  def validate_api_version
    requested_version = extract_version_from_accept_header

    # If no version specified, default to v1
    return if requested_version.nil?

    # Check if version is supported
    unless SUPPORTED_VERSIONS.include?(requested_version)
      render_version_error(
        t("api.errors.version_error.unsupported", version: requested_version)
      )
      return
    end

    # Check if version matches controller version
    controller_version = self.class.get_api_version
    if controller_version && requested_version != controller_version
      render_version_error(
        t("api.errors.version_error.mismatch",
          requested: requested_version,
          expected: controller_version)
      )
    end
  end

  # Extract version number from Accept header
  # Format: application/vnd.cadatech.billing.v1+json
  # Returns: 1 (Integer)
  def extract_version_from_accept_header
    accept_header = request.headers["Accept"]
    return nil unless accept_header

    # Match version pattern in Accept header
    match = accept_header.match(/#{Regexp.escape(VENDOR_PREFIX)}\.v(\d+)\+json/)
    return nil unless match

    match[1].to_i
  end

  # Render version error response
  def render_version_error(detail)
    render json: {
      type: "#{ERROR_DOCS_BASE_URL}/version_error",
      title: t("api.errors.version_error.title"),
      status: 400,
      detail: detail,
      instance: request.path,
      supported_versions: SUPPORTED_VERSIONS
    }, status: :bad_request
  end

  # Get current API version from controller or header
  def current_api_version
    self.class.get_api_version || extract_version_from_accept_header || 1
  end
end
