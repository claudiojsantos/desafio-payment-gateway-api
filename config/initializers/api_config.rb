# frozen_string_literal: true

module ApiConfig
  ERROR_DOCS_BASE_URL = ENV.fetch(
    "API_ERROR_DOCS_BASE_URL",
    "https://docs.hospedin.dev/errors"
  ).freeze

  ERROR_BACKTRACE_LINES = ENV.fetch("API_ERROR_BACKTRACE_LINES", "10").to_i
  ERROR_LOG_BACKTRACE = ENV.fetch("API_ERROR_LOG_BACKTRACE", "true") == "true"
  VENDOR_PREFIX = ENV.fetch(
    "API_VENDOR_PREFIX",
    "application/vnd.cadatech.billing"
  ).freeze

  DEFAULT_VERSION = ENV.fetch("API_DEFAULT_VERSION", "1").to_i
  SUPPORTED_VERSIONS = [ 1 ].freeze
  PAGINATION_DEFAULT_LIMIT = ENV.fetch("API_PAGINATION_DEFAULT_LIMIT", "25").to_i
  PAGINATION_MAX_LIMIT = ENV.fetch("API_PAGINATION_MAX_LIMIT", "100").to_i
  IDEMPOTENCY_TTL = ENV.fetch("API_IDEMPOTENCY_TTL_SECONDS", "86400").to_i
  IDEMPOTENCY_LOCK_TIMEOUT = ENV.fetch("API_IDEMPOTENCY_LOCK_TIMEOUT_SECONDS", "30").to_i
  IDEMPOTENCY_ENFORCE_DISTRIBUTED_CACHE = ENV.fetch(
    "API_IDEMPOTENCY_ENFORCE_DISTRIBUTED_CACHE",
    Rails.env.production?.to_s
  ) == "true"

  class << self
    def validate!
      validate_pagination!
      validate_idempotency!
      validate_versioning!
    end

    private

    def validate_pagination!
      if PAGINATION_DEFAULT_LIMIT > PAGINATION_MAX_LIMIT
        raise ConfigurationError, "API_PAGINATION_DEFAULT_LIMIT (#{PAGINATION_DEFAULT_LIMIT}) cannot be greater than API_PAGINATION_MAX_LIMIT (#{PAGINATION_MAX_LIMIT})"
      end

      if PAGINATION_MAX_LIMIT > 1000
        Rails.logger.warn("⚠️  API_PAGINATION_MAX_LIMIT is very high (#{PAGINATION_MAX_LIMIT}). Consider reducing for better performance.")
      end
    end

    def validate_idempotency!
      if IDEMPOTENCY_TTL < 3600
        Rails.logger.warn("⚠️  API_IDEMPOTENCY_TTL_SECONDS is very low (#{IDEMPOTENCY_TTL}s). Minimum recommended: 3600s (1 hour).")
      end

      if IDEMPOTENCY_LOCK_TIMEOUT > 300
        Rails.logger.warn("⚠️  API_IDEMPOTENCY_LOCK_TIMEOUT_SECONDS is very high (#{IDEMPOTENCY_LOCK_TIMEOUT}s). May cause deadlocks.")
      end
    end

    def validate_versioning!
      unless SUPPORTED_VERSIONS.include?(DEFAULT_VERSION)
        raise ConfigurationError, "API_DEFAULT_VERSION (#{DEFAULT_VERSION}) must be in SUPPORTED_VERSIONS #{SUPPORTED_VERSIONS}"
      end
    end
  end

  class ConfigurationError < StandardError; end
end

ApiConfig.validate! unless Rails.env.test?
