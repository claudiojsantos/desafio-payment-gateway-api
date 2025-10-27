require 'rails_helper'

RSpec.describe Invoice, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:invoice)).to be_valid
    end
  end

  describe 'associations' do
    it { should belong_to(:customer) }
    it { should belong_to(:subscription) }
    it { should belong_to(:product) }
    it { should belong_to(:consolidated_invoice).optional }
  end

  describe 'validations' do
    subject { create(:invoice) }

    it { should validate_presence_of(:external_id) }
    it { should validate_presence_of(:amount_cents) }
    it { should validate_presence_of(:status) }
    it { should validate_presence_of(:due_date) }
    it { should validate_uniqueness_of(:external_id).scoped_to(:tenant_id) }

    context 'amount_cents validation with MoneyValidator' do
      it 'accepts valid amount' do
        invoice = build(:invoice, amount_cents: 10000)
        expect(invoice).to be_valid
      end

      it 'rejects amount below minimum' do
        invoice = build(:invoice, amount_cents: 50)
        expect(invoice).not_to be_valid
        expect(invoice.errors[:amount_cents]).to include(match(/must be at least/i))
      end

      it 'rejects nil amount' do
        invoice = build(:invoice, amount_cents: nil)
        expect(invoice).not_to be_valid
      end
    end

    context 'status validation with CategoryValidator' do
      it 'accepts valid statuses' do
        %w[draft pending paid canceled overdue].each do |status|
          invoice = build(:invoice, status: status)
          expect(invoice).to be_valid
        end
      end

      it 'rejects invalid status' do
        invoice = build(:invoice, status: 'invalid_status')
        expect(invoice).not_to be_valid
        expect(invoice.errors[:status]).to include(match(/must be one of/))
      end
    end
  end

  describe 'concerns' do
    describe 'Tenantable' do
      let(:invoice1) { create(:invoice, tenant_id: 1) }
      let(:invoice2) { create(:invoice, tenant_id: 2) }

      it 'filters by tenant' do
        results = Invoice.for_tenant(1)
        expect(results).to include(invoice1)
        expect(results).not_to include(invoice2)
      end

      it 'checks if belongs to tenant' do
        expect(invoice1.belongs_to_tenant?(1)).to be true
        expect(invoice1.belongs_to_tenant?(2)).to be false
      end
    end

    describe 'GatewaySyncable' do
      let(:synced_invoice) { create(:invoice, :with_pagarme) }
      let(:unsynced_invoice) { create(:invoice) }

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
      let(:invoice) { create(:invoice) }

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
    let(:subscription) { create(:subscription, customer: customer) }
    let(:product) { create(:product, :pms) }
    let(:other_product) { create(:product, :res) }

    describe '.for_subscription' do
      it 'filters by subscription' do
        invoice = create(:invoice, subscription: subscription)
        other_invoice = create(:invoice)

        results = Invoice.for_subscription(subscription)
        expect(results).to include(invoice)
        expect(results).not_to include(other_invoice)
      end
    end

    describe '.for_customer' do
      it 'filters by customer' do
        invoice = create(:invoice, customer: customer)
        other_invoice = create(:invoice)

        results = Invoice.for_customer(customer)
        expect(results).to include(invoice)
        expect(results).not_to include(other_invoice)
      end
    end

    describe '.for_product' do
      it 'filters by product' do
        invoice = create(:invoice, product: product)
        other_invoice = create(:invoice, product: other_product)

        results = Invoice.for_product(product)
        expect(results).to include(invoice)
        expect(results).not_to include(other_invoice)
      end
    end

    describe '.for_billing_period' do
      it 'filters by billing period' do
        invoice = create(:invoice, billing_period: "2025-10")
        other_invoice = create(:invoice, billing_period: "2025-11")

        results = Invoice.for_billing_period("2025-10")
        expect(results).to include(invoice)
        expect(results).not_to include(other_invoice)
      end
    end

    describe 'status scopes' do
      let!(:draft_invoice) { create(:invoice, :draft) }
      let!(:pending_invoice) { create(:invoice, :pending) }
      let!(:paid_invoice) { create(:invoice, :paid) }
      let!(:overdue_invoice) { create(:invoice, :overdue) }
      let!(:canceled_invoice) { create(:invoice, :canceled) }

      it '.draft returns only draft invoices' do
        expect(Invoice.draft).to include(draft_invoice)
        expect(Invoice.draft).not_to include(pending_invoice, paid_invoice, overdue_invoice, canceled_invoice)
      end

      it '.pending returns only pending invoices' do
        expect(Invoice.pending).to include(pending_invoice)
        expect(Invoice.pending).not_to include(draft_invoice, paid_invoice, overdue_invoice, canceled_invoice)
      end

      it '.paid returns only paid invoices' do
        expect(Invoice.paid).to include(paid_invoice)
        expect(Invoice.paid).not_to include(draft_invoice, pending_invoice, overdue_invoice, canceled_invoice)
      end

      it '.overdue returns only overdue invoices' do
        expect(Invoice.overdue).to include(overdue_invoice)
        expect(Invoice.overdue).not_to include(draft_invoice, pending_invoice, paid_invoice, canceled_invoice)
      end

      it '.canceled returns only canceled invoices' do
        expect(Invoice.canceled).to include(canceled_invoice)
        expect(Invoice.canceled).not_to include(draft_invoice, pending_invoice, paid_invoice, overdue_invoice)
      end
    end

    describe '.due_soon' do
      it 'returns invoices due within 7 days' do
        due_soon = create(:invoice, :due_soon)
        far_future = create(:invoice, due_date: 30.days.from_now)

        results = Invoice.due_soon
        expect(results).to include(due_soon)
        expect(results).not_to include(far_future)
      end
    end

    describe '.past_due' do
      it 'returns unpaid invoices past due date' do
        past_due = create(:invoice, :past_due)
        paid_past = create(:invoice, :paid, due_date: 5.days.ago)
        future = create(:invoice, due_date: 5.days.from_now)

        results = Invoice.past_due
        expect(results).to include(past_due)
        expect(results).not_to include(paid_past, future)
      end
    end
  end

  describe 'instance methods' do
    describe 'status check methods' do
      it '#draft? returns true for draft status' do
        invoice = build(:invoice, :draft)
        expect(invoice.draft?).to be true
      end

      it '#pending? returns true for pending status' do
        invoice = build(:invoice, :pending)
        expect(invoice.pending?).to be true
      end

      it '#paid? returns true for paid status' do
        invoice = build(:invoice, :paid)
        expect(invoice.paid?).to be true
      end

      it '#overdue? returns true for overdue status' do
        invoice = build(:invoice, :overdue)
        expect(invoice.overdue?).to be true
      end

      it '#canceled? returns true for canceled status' do
        invoice = build(:invoice, :canceled)
        expect(invoice.canceled?).to be true
      end
    end

    describe '#past_due?' do
      it 'returns true when due date passed and not paid' do
        invoice = build(:invoice, status: "pending", due_date: 5.days.ago)
        expect(invoice.past_due?).to be true
      end

      it 'returns false when paid' do
        invoice = build(:invoice, status: "paid", due_date: 5.days.ago)
        expect(invoice.past_due?).to be false
      end

      it 'returns false when canceled' do
        invoice = build(:invoice, status: "canceled", due_date: 5.days.ago)
        expect(invoice.past_due?).to be false
      end

      it 'returns false when due date is in future' do
        invoice = build(:invoice, status: "pending", due_date: 5.days.from_now)
        expect(invoice.past_due?).to be false
      end
    end

    describe '#due_soon?' do
      it 'returns true when due within 7 days' do
        invoice = build(:invoice, due_date: 3.days.from_now)
        expect(invoice.due_soon?).to be true
      end

      it 'returns false when due beyond 7 days' do
        invoice = build(:invoice, due_date: 10.days.from_now)
        expect(invoice.due_soon?).to be false
      end

      it 'returns false when already past due' do
        invoice = build(:invoice, due_date: 2.days.ago)
        expect(invoice.due_soon?).to be false
      end
    end
  end
end
