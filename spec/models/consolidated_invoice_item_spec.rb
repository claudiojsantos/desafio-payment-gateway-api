require 'rails_helper'

RSpec.describe ConsolidatedInvoiceItem, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(create(:consolidated_invoice_item)).to be_valid
    end
  end

  describe 'associations' do
    it { should belong_to(:consolidated_invoice) }
    it { should belong_to(:invoice) }
  end

  describe 'validations' do
    subject { create(:consolidated_invoice_item) }

    it { should validate_presence_of(:consolidated_invoice_id) }
    it { should validate_presence_of(:invoice_id) }
    it { should validate_uniqueness_of(:invoice_id) }

    context 'invoice uniqueness' do
      it 'prevents same invoice from being added to multiple consolidated invoices' do
        invoice = create(:invoice)
        consolidated_invoice1 = create(:consolidated_invoice)
        consolidated_invoice2 = create(:consolidated_invoice)

        item1 = create(:consolidated_invoice_item, consolidated_invoice: consolidated_invoice1, invoice: invoice)
        expect(item1).to be_valid

        item2 = build(:consolidated_invoice_item, consolidated_invoice: consolidated_invoice2, invoice: invoice)
        expect(item2).not_to be_valid
        expect(item2.errors[:invoice_id]).to be_present
      end
    end
  end

  describe 'scopes' do
    let(:consolidated_invoice) { create(:consolidated_invoice) }
    let(:other_consolidated_invoice) { create(:consolidated_invoice) }
    let(:invoice) { create(:invoice) }

    describe '.for_consolidated_invoice' do
      it 'filters by consolidated_invoice' do
        item = create(:consolidated_invoice_item, consolidated_invoice: consolidated_invoice)
        other_item = create(:consolidated_invoice_item, consolidated_invoice: other_consolidated_invoice)

        results = ConsolidatedInvoiceItem.for_consolidated_invoice(consolidated_invoice)
        expect(results).to include(item)
        expect(results).not_to include(other_item)
      end
    end

    describe '.for_invoice' do
      it 'filters by invoice' do
        item = create(:consolidated_invoice_item, invoice: invoice)
        other_item = create(:consolidated_invoice_item)

        results = ConsolidatedInvoiceItem.for_invoice(invoice)
        expect(results).to include(item)
        expect(results).not_to include(other_item)
      end
    end
  end
end
