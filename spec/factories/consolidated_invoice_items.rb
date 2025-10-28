FactoryBot.define do
  factory :consolidated_invoice_item do
    consolidated_invoice
    invoice
  end
end
