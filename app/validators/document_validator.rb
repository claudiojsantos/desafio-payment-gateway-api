# frozen_string_literal: true

# Custom validator for Brazilian CPF and CNPJ documents
# Usage in models:
#   validates :doc_number, document: true
#   validates :doc_number, document: { allow_blank: false }
class DocumentValidator < ActiveModel::EachValidator
  CPF_LENGTH = 11
  CNPJ_LENGTH = 14

  def validate_each(record, attribute, value)
    return if value.blank? && options[:allow_blank]

    if value.blank?
      record.errors.add(attribute, :blank, **options)
      return
    end

    clean_doc = value.to_s.gsub(/\D/, "")

    validate_length(record, attribute, clean_doc)
    validate_not_all_same(record, attribute, clean_doc)
    validate_checksum(record, attribute, clean_doc)
  end

  private

  def validate_length(record, attribute, clean_doc)
    return if [ CPF_LENGTH, CNPJ_LENGTH ].include?(clean_doc.length)

    record.errors.add(
      attribute,
      :invalid_length,
      **options.merge(message: "must be #{CPF_LENGTH} digits (CPF) or #{CNPJ_LENGTH} digits (CNPJ)")
    )
  end

  def validate_not_all_same(record, attribute, clean_doc)
    return unless clean_doc.chars.uniq.length == 1

    record.errors.add(
      attribute,
      :all_same_digits,
      **options.merge(message: "cannot have all identical digits")
    )
  end

  def validate_checksum(record, attribute, clean_doc)
    case clean_doc.length
    when CPF_LENGTH
      validate_cpf_checksum(record, attribute, clean_doc)
    when CNPJ_LENGTH
      validate_cnpj_checksum(record, attribute, clean_doc)
    end
  end

  def validate_cpf_checksum(record, attribute, cpf)
    digits = cpf.chars.map(&:to_i)

    sum = (0..8).sum { |i| digits[i] * (10 - i) }
    check1 = ((sum * 10) % 11) % 10

    sum = (0..9).sum { |i| digits[i] * (11 - i) }
    check2 = ((sum * 10) % 11) % 10

    return if digits[9] == check1 && digits[10] == check2

    record.errors.add(
      attribute,
      :invalid_cpf,
      **options.merge(message: "has invalid CPF checksum")
    )
  end

  def validate_cnpj_checksum(record, attribute, cnpj)
    digits = cnpj.chars.map(&:to_i)

    weights1 = [ 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2 ]
    sum = (0..11).sum { |i| digits[i] * weights1[i] }
    check1 = (sum % 11) < 2 ? 0 : 11 - (sum % 11)

    weights2 = [ 6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2 ]
    sum = (0..12).sum { |i| digits[i] * weights2[i] }
    check2 = (sum % 11) < 2 ? 0 : 11 - (sum % 11)

    return if digits[12] == check1 && digits[13] == check2

    record.errors.add(
      attribute,
      :invalid_cnpj,
      **options.merge(message: "has invalid CNPJ checksum")
    )
  end
end
