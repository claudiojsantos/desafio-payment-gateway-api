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

  IDEMPOTENCY_TTL = ApiConfig::IDEMPOTENCY_TTL
  ERROR_DOCS_BASE_URL = ApiConfig::ERROR_DOCS_BASE_URL

  included do
    validate_distributed_cache_store! if Rails.env.production? || Rails.env.staging?
  end

  class_methods do
    def validate_distributed_cache_store!
      cache_store_name = Rails.cache.class.name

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
  end

  private

  def ensure_idempotent
    idempotency_key = extract_idempotency_key

    unless idempotency_key
      return yield
    end

    cached_response = fetch_cached_response(idempotency_key)

    if cached_response
      if body_hash_matches?(cached_response)
        render json: cached_response[:response], status: cached_response[:status]
        return
      else
        render_idempotency_conflict
        return
      end
    end

    lock_key = "idempotency:lock:#{idempotency_key}"

    lock_acquired = Rails.cache.write(
      lock_key,
      true,
      unless_exist: true,
      expires_in: 30.seconds
    )

    unless lock_acquired
      render_idempotency_conflict(I18n.t("api.errors.idempotency.processing"))
      return
    end

    begin
      result = yield

      cache_response(idempotency_key, result)

      result
    ensure
      Rails.cache.delete(lock_key)
    end
  end

  def extract_idempotency_key
    key = request.headers["Idempotency-Key"]
    return nil unless key.present?

    unless key.match?(/\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i)
      render_invalid_idempotency_key
      return nil
    end

    key
  end

  def request_body_hash
    @request_body_hash ||= Digest::SHA256.hexdigest(request.raw_post)
  end

  def fetch_cached_response(idempotency_key)
    cache_key = "idempotency:response:#{idempotency_key}"
    Rails.cache.read(cache_key)
  end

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
  end

  def body_hash_matches?(cached_response)
    cached_response[:body_hash] == request_body_hash
  end

  def render_idempotency_conflict(detail = nil)
    render json: {
      type: "#{ERROR_DOCS_BASE_URL}/idempotency_conflict",
      title: I18n.t("api.errors.idempotency.conflict.title"),
      status: 409,
      detail: detail || I18n.t("api.errors.idempotency.conflict.detail"),
      instance: request.path
    }, status: :conflict
  end

  def render_invalid_idempotency_key
    render json: {
      type: "#{ERROR_DOCS_BASE_URL}/invalid_idempotency_key",
      title: I18n.t("api.errors.idempotency.invalid_key.title"),
      status: 400,
      detail: I18n.t("api.errors.idempotency.invalid_key.detail"),
      instance: request.path
    }, status: :bad_request
  end
end
