# frozen_string_literal: true

# Result monad for handling success/failure in service objects
# Provides a clean, functional approach to error handling without exceptions
#
# Usage in services:
#   class CreateChargeService
#     def call(params)
#       # Validation
#       return Result.failure(error: "Invalid amount") unless valid_amount?(params[:amount])
#
#       # Business logic
#       charge = Charge.create!(params)
#       Result.success(value: charge)
#     rescue ActiveRecord::RecordInvalid => e
#       Result.failure(error: { message: e.message, details: e.record.errors })
#     end
#   end
#
# Usage in controllers:
#   result = CreateChargeService.new.call(params)
#   if result.success?
#     render json: result.value, status: :created
#   else
#     render json: { error: result.error }, status: :unprocessable_entity
#   end
class Result
  attr_reader :value, :error

  def initialize(success:, value: nil, error: nil)
    @success = success
    @value = value
    @error = error
  end

  # Check if result represents a success
  def success?
    @success
  end

  # Check if result represents a failure
  def failure?
    !@success
  end

  # Create a successful result
  # @param value [Object] The success value
  # @return [Result] Success result
  def self.success(value: nil)
    new(success: true, value: value)
  end

  # Create a failed result
  # @param error [Object] The error object (can be string, hash, or exception)
  # @return [Result] Failure result
  def self.failure(error:)
    new(success: false, error: normalize_error(error))
  end

  # Normalize error into consistent format
  def self.normalize_error(error)
    case error
    when String
      { message: error, type: "error" }
    when Hash
      error
    when Exception
      {
        message: error.message,
        type: error.class.name,
        backtrace: error.backtrace&.first(5)
      }
    else
      { message: error.to_s, type: "error" }
    end
  end

  # Map over the value if success, otherwise return self
  # @yield [value] The success value
  # @return [Result] New result with mapped value
  def map
    return self if failure?

    begin
      Result.success(value: yield(@value))
    rescue StandardError => e
      Result.failure(error: e)
    end
  end

  # Flat map over the value if success (for chaining Results)
  # @yield [value] The success value
  # @return [Result] Result returned by the block
  def flat_map
    return self if failure?

    begin
      yield(@value)
    rescue StandardError => e
      Result.failure(error: e)
    end
  end

  # Execute block on success
  # @yield [value] The success value
  # @return [Result] Self for chaining
  def on_success
    yield(@value) if success?
    self
  end

  # Execute block on failure
  # @yield [error] The error object
  # @return [Result] Self for chaining
  def on_failure
    yield(@error) if failure?
    self
  end

  # Get value or raise error
  # @raise [RuntimeError] If result is a failure
  # @return [Object] The success value
  def value!
    raise "Cannot get value from failed result: #{@error}" if failure?

    @value
  end

  # Get value or return default
  # @param default [Object] Default value to return on failure
  # @return [Object] The success value or default
  def value_or(default)
    success? ? @value : default
  end

  # Convert to hash representation
  def to_h
    if success?
      { success: true, value: @value }
    else
      { success: false, error: @error }
    end
  end

  # String representation
  def to_s
    if success?
      "#<Result::Success value=#{@value.inspect}>"
    else
      "#<Result::Failure error=#{@error.inspect}>"
    end
  end

  alias_method :inspect, :to_s
end
