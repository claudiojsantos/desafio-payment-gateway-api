require 'rails_helper'

RSpec.describe InvoiceStatus, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:invoice_status)).to be_valid
    end
  end

  describe 'validations' do
    subject { create(:invoice_status) }

    it { should validate_presence_of(:code) }
    it { should validate_uniqueness_of(:code) }
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:category) }

    context 'category validation with CategoryValidator' do
      it 'accepts valid categories' do
        %w[open closed canceled].each do |category|
          invoice_status = build(:invoice_status, category: category)
          expect(invoice_status).to be_valid
        end
      end

      it 'rejects invalid category' do
        invoice_status = build(:invoice_status, category: 'invalid_category')
        expect(invoice_status).not_to be_valid
        expect(invoice_status.errors[:category]).to include(match(/must be one of/))
      end
    end
  end

  describe 'concerns' do
    describe 'Statusable' do
      it 'includes Statusable concern' do
        expect(InvoiceStatus.ancestors).to include(Statusable)
      end

      it 'provides to_s method returning name' do
        invoice_status = build(:invoice_status, name: 'Paid')
        expect(invoice_status.to_s).to eq('Paid')
      end
    end

    describe 'Categorizable' do
      it 'includes Categorizable concern' do
        expect(InvoiceStatus.ancestors).to include(Categorizable)
      end

      it 'provides matches_category? method' do
        invoice_status = build(:invoice_status, category: 'open')
        expect(invoice_status.matches_category?(:open)).to be true
        expect(invoice_status.matches_category?(:closed)).to be false
      end
    end
  end

  describe 'scopes' do
    let!(:draft_status) { create(:invoice_status, :draft) }
    let!(:pending_status) { create(:invoice_status, :pending) }
    let!(:paid_status) { create(:invoice_status, :paid) }
    let!(:overdue_status) { create(:invoice_status, :overdue) }
    let!(:canceled_status) { create(:invoice_status, :canceled) }

    describe '.open' do
      it 'returns only open category statuses' do
        results = InvoiceStatus.open
        expect(results).to include(draft_status, pending_status, overdue_status)
        expect(results).not_to include(paid_status, canceled_status)
      end
    end

    describe '.closed' do
      it 'returns only closed category statuses' do
        results = InvoiceStatus.closed
        expect(results).to include(paid_status)
        expect(results).not_to include(draft_status, pending_status, overdue_status, canceled_status)
      end
    end

    describe '.canceled' do
      it 'returns only canceled category statuses' do
        results = InvoiceStatus.canceled
        expect(results).to include(canceled_status)
        expect(results).not_to include(draft_status, pending_status, paid_status, overdue_status)
      end
    end

    describe '.payable' do
      it 'returns only payable statuses' do
        results = InvoiceStatus.payable
        expect(results).to include(draft_status, pending_status, overdue_status)
        expect(results).not_to include(paid_status, canceled_status)
      end
    end

    describe '.non_payable' do
      it 'returns only non-payable statuses' do
        results = InvoiceStatus.non_payable
        expect(results).to include(paid_status, canceled_status)
        expect(results).not_to include(draft_status, pending_status, overdue_status)
      end
    end
  end

  describe 'instance methods' do
    describe 'category check methods' do
      it '#open? returns true for open category' do
        invoice_status = build(:invoice_status, :draft)
        expect(invoice_status.open?).to be true
      end

      it '#closed? returns true for closed category' do
        invoice_status = build(:invoice_status, :paid)
        expect(invoice_status.closed?).to be true
      end

      it '#canceled? returns true for canceled category' do
        invoice_status = build(:invoice_status, :canceled)
        expect(invoice_status.canceled?).to be true
      end
    end

    describe '#payable?' do
      it 'returns true when payable is true' do
        invoice_status = build(:invoice_status, :pending)
        expect(invoice_status.payable?).to be true
      end

      it 'returns false when payable is false' do
        invoice_status = build(:invoice_status, :paid)
        expect(invoice_status.payable?).to be false
      end
    end

    describe '#non_payable?' do
      it 'returns true when payable is false' do
        invoice_status = build(:invoice_status, :paid)
        expect(invoice_status.non_payable?).to be true
      end

      it 'returns false when payable is true' do
        invoice_status = build(:invoice_status, :pending)
        expect(invoice_status.non_payable?).to be false
      end
    end
  end
end
