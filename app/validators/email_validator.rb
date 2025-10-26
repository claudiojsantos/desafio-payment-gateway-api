# frozen_string_literal: true

# Custom email validator with enhanced validation rules
# Usage in models:
#   validates :email, email: true
#   validates :email, email: { allow_disposable: false }
class EmailValidator < ActiveModel::EachValidator
  DISPOSABLE_DOMAINS = %w[
    tempmail.com
    throwaway.email
    guerrillamail.com
    mailinator.com
    10minutemail.com
    trashmail.com
    yopmail.com
  ].freeze

  EMAIL_REGEX = /\A[a-zA-Z0-9.!#$%&'*+\/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*\z/

  def validate_each(record, attribute, value)
    return if value.blank? && options[:allow_blank]

    if value.blank?
      record.errors.add(attribute, :blank, **options)
      return
    end

    normalized_email = value.to_s.strip.downcase

    validate_format(record, attribute, normalized_email)
    validate_disposable(record, attribute, normalized_email) unless options[:allow_disposable]
    validate_length(record, attribute, normalized_email)
  end

  private

  def validate_format(record, attribute, email)
    return if email.match?(EMAIL_REGEX)

    record.errors.add(
      attribute,
      :invalid_format,
      **options.merge(message: "is not a valid email address")
    )
  end

  def validate_disposable(record, attribute, email)
    domain = email.split("@").last
    return unless DISPOSABLE_DOMAINS.include?(domain)

    record.errors.add(
      attribute,
      :disposable_email,
      **options.merge(message: "cannot be from a disposable email provider")
    )
  end

  def validate_length(record, attribute, email)
    return unless email.length > 254

    record.errors.add(
      attribute,
      :too_long,
      **options.merge(message: "is too long (maximum is 254 characters)")
    )
  end
end
