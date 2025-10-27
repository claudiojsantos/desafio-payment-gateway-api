# frozen_string_literal: true

# BrazilianDocument concern
#
# Provides document formatting methods for Brazilian CPF/CNPJ
#
# Usage:
#   class Customer < ApplicationRecord
#     include BrazilianDocument
#   end
#
#   customer.masked_doc_number      # => "123.***.***-09"
#   customer.formatted_doc_number   # => "123.456.789-09"
#
module BrazilianDocument
  extend ActiveSupport::Concern

  CPF_LENGTH = 11
  CNPJ_LENGTH = 14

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

  private

  def document_type
    return :cpf if clean_doc_number&.length == CPF_LENGTH
    return :cnpj if clean_doc_number&.length == CNPJ_LENGTH

    :unknown
  end

  def clean_doc_number
    doc_number&.gsub(/\D/, "")
  end
end
