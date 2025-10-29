# frozen_string_literal: true

# Concern for handling idempotent requests via Idempotency-Key header
# Prevents duplicate processing of POST/PUT requests
#
# IMPORTANT: REQUIRES DISTRIBUTED CACHE (Redis/Memcached) IN PRODUCTION
# - Development: memory_store is acceptable for single-process testing
# - Production: MUST use Redis or Memcached for multi-server/worker environments
# - Without distributed cache, idempotency will fail across different processes
#
# Configuration (config/environments/production.rb):
#   config.cache_store = :redis_cache_store, {
#     url: ENV['REDIS_URL'],
#     namespace: 'billing_cache',
#     expires_in: 90.minutes
#   }
#
# Usage in controller:
#   class Api::V1::ChargesController < Api::V1::BaseController
#     include Idempotent
#
#     def create
#       ensure_idempotent do
#         # ... business logic
#       end
#     end
#   end
#
# Request format:
#   POST /v1/charges
#   Headers:
#     Idempotency-Key: 550e8400-e29b-41d4-a716-446655440000
#
# How it works:
# 1. First request with key: processes normally, stores result
# 2. Retry with same key + same body hash: returns stored result (200)
# 3. Retry with same key + different body hash: returns 409 Conflict
#
# - "Idempotência: Header Idempotency-Key obrigatório em POST/PUT que causem efeitos"
# - "Armazenar hash do request + lock por chave"
# - "Retornar 409 se hash divergir para mesma chave"
module Idempotent
  extend ActiveSupport::Concern

  # Use centralized configuration from initializer
  # Configured via ENV: API_IDEMPOTENCY_TTL_SECONDS, API_ERROR_DOCS_BASE_URL
  IDEMPOTENCY_TTL = ApiConfig::IDEMPOTENCY_TTL
  ERROR_DOCS_BASE_URL = ApiConfig::ERROR_DOCS_BASE_URL

  included do
    # Validate cache store on inclusion (only in production/staging)
    if Rails.env.production? || Rails.env.staging?
      validate_distributed_cache_store!
    elsif Rails.env.development?
      warn_about_cache_store
    end
  end

  class_methods do
    # Validate that a distributed cache store is configured
    # Raises error in production if using memory_store
    def validate_distributed_cache_store!
      cache_store_name = Rails.cache.class.name

      # Acceptable distributed stores
      distributed_stores = %w[
        ActiveSupport::Cache::RedisCacheStore
        ActiveSupport::Cache::MemCacheStore
      ]

      return if distributed_stores.include?(cache_store_name)

      raise <<~ERROR
        ❌ Idempotent concern requires distributed cache store in production!

        Current cache store: #{cache_store_name}
        Required: Redis or Memcached

        Configure in config/environments/production.rb:
          config.cache_store = :redis_cache_store, { url: ENV['REDIS_URL'] }
      ERROR
    end

    # Warn in development about cache store limitations
    def warn_about_cache_store
      cache_store_name = Rails.cache.class.name

      if cache_store_name == "ActiveSupport::Cache::MemoryStore"
        Rails.logger.warn(<<~WARNING)
          ⚠️  Idempotent concern is using MemoryStore (development only)

          This is acceptable for single-process development, but will NOT work
          in production with multiple workers/servers.

          Configure Redis for production in config/environments/production.rb
        WARNING
      end
    end
  end

  private

  # Ensure the request is idempotent
  # Yields to the block if this is the first time processing the key
  # Returns cached result if key has been processed before
  def ensure_idempotent
    idempotency_key = extract_idempotency_key

    # If no key provided, skip idempotency check
    unless idempotency_key
      return yield
    end

    # Check if key has been processed before
    cached_response = fetch_cached_response(idempotency_key)

    if cached_response
      # Verify body hash matches
      if body_hash_matches?(cached_response)
        # Return cached result
        render json: cached_response[:response], status: cached_response[:status]
        return
      else
        # Different body with same key = conflict
        render_idempotency_conflict
        return
      end
    end

    # Acquire lock to prevent concurrent processing
    lock_key = "idempotency:lock:#{idempotency_key}"

    lock_acquired = Rails.cache.write(
      lock_key,
      true,
      unless_exist: true,
      expires_in: 30.seconds
    )

    unless lock_acquired
      render_idempotency_conflict(t("api.errors.idempotency.processing"))
      return
    end

    begin
      # Process the request
      result = yield

      # Cache the result
      cache_response(idempotency_key, result)

      result
    ensure
      # Release lock
      Rails.cache.delete(lock_key)
    end
  end

  # Extract Idempotency-Key from headers
  def extract_idempotency_key
    key = request.headers["Idempotency-Key"]
    return nil unless key.present?

    # Validate UUID format
    unless key.match?(/\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i)
      render_invalid_idempotency_key
      return nil
    end

    key
  end

  # Generate hash of request body for comparison
  def request_body_hash
    @request_body_hash ||= Digest::SHA256.hexdigest(request.raw_post)
  end

  # Fetch cached response for idempotency key
  def fetch_cached_response(idempotency_key)
    cache_key = "idempotency:response:#{idempotency_key}"
    Rails.cache.read(cache_key)
  end

  # Cache response for idempotency key
  def cache_response(idempotency_key, result)
    cache_key = "idempotency:response:#{idempotency_key}"

    cached_data = {
      response: result,
      status: response.status,
      body_hash: request_body_hash,
      cached_at: Time.current.iso8601
    }

    Rails.cache.write(
      cache_key,
      cached_data,
      expires_in: IDEMPOTENCY_TTL
    )

    Rails.logger.info({
      event: "idempotency_cached",
      idempotency_key: idempotency_key,
      status: response.status,
      request_id: request.request_id
    }.to_json)
  end

  # Check if body hash matches cached request
  def body_hash_matches?(cached_response)
    cached_response[:body_hash] == request_body_hash
  end

  # Render 409 Conflict for idempotency violation
  def render_idempotency_conflict(detail = nil)
    render json: {
      type: "#{ERROR_DOCS_BASE_URL}/idempotency_conflict",
      title: t("api.errors.idempotency.conflict.title"),
      status: 409,
      detail: detail || t("api.errors.idempotency.conflict.detail"),
      instance: request.path
    }, status: :conflict
  end

  # Render 400 Bad Request for invalid idempotency key format
  def render_invalid_idempotency_key
    render json: {
      type: "#{ERROR_DOCS_BASE_URL}/invalid_idempotency_key",
      title: t("api.errors.idempotency.invalid_key.title"),
      status: 400,
      detail: t("api.errors.idempotency.invalid_key.detail"),
      instance: request.path
    }, status: :bad_request
  end
end
