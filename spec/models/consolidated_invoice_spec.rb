require 'rails_helper'

RSpec.describe ConsolidatedInvoice, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:consolidated_invoice)).to be_valid
    end
  end

  describe 'associations' do
    it { should belong_to(:customer) }
    it { should belong_to(:billable_context).optional }
    it { should have_many(:consolidated_invoice_items).dependent(:destroy) }
    it { should have_many(:invoices).through(:consolidated_invoice_items) }
  end

  describe 'validations' do
    subject { create(:consolidated_invoice) }

    it { should validate_presence_of(:external_id) }
    it { should validate_presence_of(:total_amount_cents) }
    it { should validate_presence_of(:status) }
    it { should validate_presence_of(:due_date) }
    it { should validate_uniqueness_of(:external_id).scoped_to(:tenant_id) }

    context 'total_amount_cents validation with MoneyValidator' do
      it 'accepts valid amounts' do
        invoice = build(:consolidated_invoice, total_amount_cents: 10000)
        expect(invoice).to be_valid
      end

      it 'rejects amount below minimum' do
        invoice = build(:consolidated_invoice, total_amount_cents: 50)
        expect(invoice).not_to be_valid
        expect(invoice.errors[:total_amount_cents]).to include(match(/must be at least/i))
      end

      it 'rejects zero amount' do
        invoice = build(:consolidated_invoice, total_amount_cents: 0)
        expect(invoice).not_to be_valid
        expect(invoice.errors[:total_amount_cents]).to be_present
      end

      it 'rejects negative amount' do
        invoice = build(:consolidated_invoice, total_amount_cents: -100)
        expect(invoice).not_to be_valid
        expect(invoice.errors[:total_amount_cents]).to be_present
      end

      it 'rejects nil amount' do
        invoice = build(:consolidated_invoice, total_amount_cents: nil)
        expect(invoice).not_to be_valid
      end
    end

    context 'status validation' do
      it 'accepts valid statuses' do
        %w[pending paid failed canceled void].each do |status|
          invoice = build(:consolidated_invoice, status: status)
          expect(invoice).to be_valid
        end
      end

      it 'rejects invalid status' do
        invoice = build(:consolidated_invoice, status: 'invalid_status')
        expect(invoice).not_to be_valid
        expect(invoice.errors[:status]).to be_present
      end
    end
  end

  describe 'concerns' do
    describe 'Tenantable' do
      let(:invoice1) { create(:consolidated_invoice, tenant_id: 1) }
      let(:invoice2) { create(:consolidated_invoice, tenant_id: 2) }

      it 'filters by tenant' do
        results = ConsolidatedInvoice.for_tenant(1)
        expect(results).to include(invoice1)
        expect(results).not_to include(invoice2)
      end

      it 'checks if belongs to tenant' do
        expect(invoice1.belongs_to_tenant?(1)).to be true
        expect(invoice1.belongs_to_tenant?(2)).to be false
      end
    end

    describe 'GatewaySyncable' do
      let(:synced_invoice) { create(:consolidated_invoice, :with_pagarme) }
      let(:unsynced_invoice) { create(:consolidated_invoice) }

      it 'checks if synced with gateway' do
        expect(synced_invoice.synced_with_gateway?).to be true
        expect(unsynced_invoice.synced_with_gateway?).to be false
      end

      it 'returns gateway ID' do
        expect(synced_invoice.gateway_id).to be_present
        expect(unsynced_invoice.gateway_id).to be_nil
      end
    end

    describe 'MetadataStorage' do
      let(:invoice) { create(:consolidated_invoice) }

      it 'sets metadata key' do
        invoice.set_metadata(:notes, "Important invoice")
        expect(invoice.get_metadata(:notes)).to eq("Important invoice")
      end

      it 'merges multiple metadata keys' do
        invoice.merge_metadata(key1: "value1", key2: "value2")
        expect(invoice.get_metadata(:key1)).to eq("value1")
        expect(invoice.get_metadata(:key2)).to eq("value2")
      end

      it 'checks if metadata key exists' do
        invoice.set_metadata!(:processed, true)
        expect(invoice.metadata_key?(:processed)).to be true
        expect(invoice.metadata_key?(:nonexistent)).to be false
      end
    end
  end

  describe 'scopes' do
    let(:customer) { create(:customer) }

    describe '.for_customer' do
      it 'filters by customer' do
        invoice = create(:consolidated_invoice, customer: customer)
        other_invoice = create(:consolidated_invoice)

        results = ConsolidatedInvoice.for_customer(customer)
        expect(results).to include(invoice)
        expect(results).not_to include(other_invoice)
      end
    end

    describe '.for_billing_period' do
      it 'filters by billing period' do
        invoice = create(:consolidated_invoice, billing_period: "2025-10")
        other_invoice = create(:consolidated_invoice, billing_period: "2025-11")

        results = ConsolidatedInvoice.for_billing_period("2025-10")
        expect(results).to include(invoice)
        expect(results).not_to include(other_invoice)
      end
    end

    describe 'status scopes' do
      let!(:pending_invoice) { create(:consolidated_invoice, :pending) }
      let!(:paid_invoice) { create(:consolidated_invoice, :paid) }
      let!(:failed_invoice) { create(:consolidated_invoice, :failed) }
      let!(:canceled_invoice) { create(:consolidated_invoice, :canceled) }
      let!(:void_invoice) { create(:consolidated_invoice, :void) }

      it '.pending returns only pending invoices' do
        expect(ConsolidatedInvoice.pending).to include(pending_invoice)
        expect(ConsolidatedInvoice.pending).not_to include(paid_invoice, failed_invoice, canceled_invoice, void_invoice)
      end

      it '.paid returns only paid invoices' do
        expect(ConsolidatedInvoice.paid).to include(paid_invoice)
        expect(ConsolidatedInvoice.paid).not_to include(pending_invoice, failed_invoice, canceled_invoice, void_invoice)
      end

      it '.failed returns only failed invoices' do
        expect(ConsolidatedInvoice.failed).to include(failed_invoice)
        expect(ConsolidatedInvoice.failed).not_to include(pending_invoice, paid_invoice, canceled_invoice, void_invoice)
      end

      it '.canceled returns only canceled invoices' do
        expect(ConsolidatedInvoice.canceled).to include(canceled_invoice)
        expect(ConsolidatedInvoice.canceled).not_to include(pending_invoice, paid_invoice, failed_invoice, void_invoice)
      end

      it '.void returns only void invoices' do
        expect(ConsolidatedInvoice.void).to include(void_invoice)
        expect(ConsolidatedInvoice.void).not_to include(pending_invoice, paid_invoice, failed_invoice, canceled_invoice)
      end
    end

    describe '.due_soon' do
      it 'returns invoices due within 7 days' do
        due_soon = create(:consolidated_invoice, :due_soon)
        far_future = create(:consolidated_invoice, due_date: 30.days.from_now)

        results = ConsolidatedInvoice.due_soon
        expect(results).to include(due_soon)
        expect(results).not_to include(far_future)
      end
    end

    describe '.past_due' do
      it 'returns unpaid invoices past due date' do
        past_due = create(:consolidated_invoice, :past_due)
        paid_past = create(:consolidated_invoice, :paid, due_date: 5.days.ago)
        future = create(:consolidated_invoice, due_date: 5.days.from_now)

        results = ConsolidatedInvoice.past_due
        expect(results).to include(past_due)
        expect(results).not_to include(paid_past, future)
      end
    end
  end

  describe 'instance methods' do
    describe 'status check methods' do
      it '#pending? returns true for pending status' do
        invoice = build(:consolidated_invoice, :pending)
        expect(invoice.pending?).to be true
      end

      it '#paid? returns true for paid status' do
        invoice = build(:consolidated_invoice, :paid)
        expect(invoice.paid?).to be true
      end

      it '#failed? returns true for failed status' do
        invoice = build(:consolidated_invoice, :failed)
        expect(invoice.failed?).to be true
      end

      it '#canceled? returns true for canceled status' do
        invoice = build(:consolidated_invoice, :canceled)
        expect(invoice.canceled?).to be true
      end

      it '#void? returns true for void status' do
        invoice = build(:consolidated_invoice, :void)
        expect(invoice.void?).to be true
      end
    end

    describe '#past_due?' do
      it 'returns true when due date passed and not paid' do
        invoice = build(:consolidated_invoice, status: "pending", due_date: 5.days.ago)
        expect(invoice.past_due?).to be true
      end

      it 'returns false when paid' do
        invoice = build(:consolidated_invoice, status: "paid", due_date: 5.days.ago)
        expect(invoice.past_due?).to be false
      end

      it 'returns false when canceled' do
        invoice = build(:consolidated_invoice, status: "canceled", due_date: 5.days.ago)
        expect(invoice.past_due?).to be false
      end

      it 'returns false when void' do
        invoice = build(:consolidated_invoice, status: "void", due_date: 5.days.ago)
        expect(invoice.past_due?).to be false
      end

      it 'returns false when due date is in future' do
        invoice = build(:consolidated_invoice, status: "pending", due_date: 5.days.from_now)
        expect(invoice.past_due?).to be false
      end
    end

    describe '#due_soon?' do
      it 'returns true when due within 7 days' do
        invoice = build(:consolidated_invoice, due_date: 3.days.from_now)
        expect(invoice.due_soon?).to be true
      end

      it 'returns false when due beyond 7 days' do
        invoice = build(:consolidated_invoice, due_date: 10.days.from_now)
        expect(invoice.due_soon?).to be false
      end

      it 'returns false when already past due' do
        invoice = build(:consolidated_invoice, due_date: 2.days.ago)
        expect(invoice.due_soon?).to be false
      end
    end
  end
end
