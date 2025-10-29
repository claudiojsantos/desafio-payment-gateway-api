# frozen_string_literal: true

# Concern for cursor-based pagination in API responses
# Provides consistent pagination across all list endpoints
#
# Usage in controller:
#   def index
#     @payments = Payment.where(tenant_id: current_tenant_id)
#     paginate(@payments, default_limit: 25, max_limit: 100)
#   end
#
# Query parameters:
#   - cursor: Opaque cursor for pagination (base64 encoded timestamp)
#   - limit: Number of records (default 25, max 100)
#
# Response format:
#   {
#     "data": [...],
#     "pagination": {
#       "next_cursor": "eyJjcmVhdGVkX2F0IjoiMjAyNC0w...",
#       "has_more": true,
#       "limit": 25
#     }
#   }
module ApiPagination
  extend ActiveSupport::Concern

  # Default pagination limits from ENV (with fallbacks)
  # Can be overridden per environment (development, staging, production)
  # See .env.example for configuration details
  DEFAULT_LIMIT = (ENV.fetch("API_PAGINATION_DEFAULT_LIMIT", 25)).to_i
  MAX_LIMIT = (ENV.fetch("API_PAGINATION_MAX_LIMIT", 100)).to_i

  private

  # Paginate a collection using cursor-based pagination
  # @param collection [ActiveRecord::Relation] The collection to paginate
  # @param default_limit [Integer] Default number of records per page (default: from ENV or 25)
  # @param max_limit [Integer] Maximum number of records per page (default: from ENV or 100)
  # @return [Hash] Paginated response with data and pagination metadata
  def paginate(collection, default_limit: DEFAULT_LIMIT, max_limit: MAX_LIMIT)
    limit = parse_limit(default_limit, max_limit)
    cursor = parse_cursor

    # Apply cursor filter if present
    if cursor.present?
      collection = apply_cursor(collection, cursor)
    end

    # Fetch one extra record to determine if there are more pages
    records = collection.limit(limit + 1).to_a
    has_more = records.size > limit

    # Remove the extra record if present
    records = records.take(limit) if has_more

    {
      data: records,
      pagination: {
        next_cursor: has_more ? encode_cursor(records.last) : nil,
        has_more: has_more,
        limit: limit
      }
    }
  end

  # Parse and validate limit parameter
  def parse_limit(default_limit, max_limit)
    limit = params[:limit]&.to_i || default_limit
    limit = default_limit if limit <= 0
    limit = max_limit if limit > max_limit
    limit
  end

  # Parse cursor parameter (base64 encoded JSON)
  def parse_cursor
    return nil unless params[:cursor].present?

    begin
      decoded = Base64.urlsafe_decode64(params[:cursor])
      JSON.parse(decoded, symbolize_names: true)
    rescue StandardError => e
      Rails.logger.warn({
        event: "invalid_cursor",
        cursor: params[:cursor],
        error: e.message,
        request_id: request.request_id
      }.to_json)
      nil
    end
  end

  # Apply cursor filter to collection
  # Assumes collection is ordered by created_at DESC
  def apply_cursor(collection, cursor)
    timestamp = cursor[:created_at]
    id = cursor[:id]

    return collection unless timestamp.present? && id.present?

    # Use both timestamp and id for stable pagination
    collection.where(
      "(created_at < :timestamp) OR (created_at = :timestamp AND id < :id)",
      timestamp: timestamp,
      id: id
    )
  end

  # Encode cursor from last record
  def encode_cursor(record)
    return nil unless record

    cursor_data = {
      created_at: record.created_at.iso8601(6),
      id: record.id
    }

    Base64.urlsafe_encode64(cursor_data.to_json, padding: false)
  end
end
