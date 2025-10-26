# frozen_string_literal: true

# BrazilianDocument concern - provides CPF/CNPJ helper methods
# This concern adds utility methods for working with Brazilian documents
#
# Usage:
#   class Customer < ApplicationRecord
#     include BrazilianDocument
#   end
#
#   customer.cpf?
#   customer.cnpj?
#   customer.masked_doc_number
#   customer.formatted_doc_number
module BrazilianDocument
  extend ActiveSupport::Concern

  CPF_LENGTH = 11
  CNPJ_LENGTH = 14

  included do
    scope :cpf_holders, -> { where("LENGTH(REGEXP_REPLACE(doc_number, '[^0-9]', '', 'g')) = ?", CPF_LENGTH) }
    scope :cnpj_holders, -> { where("LENGTH(REGEXP_REPLACE(doc_number, '[^0-9]', '', 'g')) = ?", CNPJ_LENGTH) }
  end

  def cpf?
    clean_doc_number&.length == CPF_LENGTH
  end

  def cnpj?
    clean_doc_number&.length == CNPJ_LENGTH
  end

  def document_type
    return :cpf if cpf?
    return :cnpj if cnpj?

    :unknown
  end

  def clean_doc_number
    doc_number&.gsub(/\D/, "")
  end

  def masked_doc_number
    return unless doc_number.present?

    clean = clean_doc_number

    case document_type
    when :cpf
      # XXX.***.***-XX
      "#{clean[0..2]}.***.***-#{clean[-2..]}"
    when :cnpj
      # XX.***.***/****-XX
      "#{clean[0..1]}.***.***/****-#{clean[-2..]}"
    else
      doc_number
    end
  end

  def formatted_doc_number
    return unless doc_number.present?

    clean = clean_doc_number

    case document_type
    when :cpf
      # XXX.XXX.XXX-XX
      "#{clean[0..2]}.#{clean[3..5]}.#{clean[6..8]}-#{clean[9..10]}"
    when :cnpj
      # XX.XXX.XXX/XXXX-XX
      "#{clean[0..1]}.#{clean[2..4]}.#{clean[5..7]}/#{clean[8..11]}-#{clean[12..13]}"
    else
      doc_number
    end
  end

  def document_label
    case document_type
    when :cpf then "CPF"
    when :cnpj then "CNPJ"
    else "Document"
    end
  end

  def entity_type
    return :individual if cpf?
    return :company if cnpj?

    :unknown
  end

  def individual?
    cpf?
  end

  def company?
    cnpj?
  end
end
