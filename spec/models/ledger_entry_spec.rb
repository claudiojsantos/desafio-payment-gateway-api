require 'rails_helper'

RSpec.describe LedgerEntry, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(create(:ledger_entry)).to be_valid
    end
  end

  describe 'validations' do
    it { should validate_presence_of(:amount_cents) }
    it { should validate_presence_of(:fee_cents) }
    it { should validate_presence_of(:net_cents) }
    it { should validate_presence_of(:direction) }
    it { should validate_presence_of(:occurred_at) }

    it { should validate_numericality_of(:amount_cents).is_greater_than(0) }
    it { should validate_numericality_of(:fee_cents).is_greater_than_or_equal_to(0) }

    it 'validates direction is either debit or credit' do
      expect(build(:ledger_entry, direction: 'debit')).to be_valid
      expect(build(:ledger_entry, direction: 'credit')).to be_valid
      expect(build(:ledger_entry, direction: 'invalid')).not_to be_valid
    end

    describe 'net_cents calculation validation' do
      it 'is valid when net_cents equals amount_cents minus fee_cents' do
        entry = build(:ledger_entry, amount_cents: 10000, fee_cents: 250, net_cents: 9750)
        expect(entry).to be_valid
      end

      it 'is invalid when net_cents does not match calculation' do
        entry = build(:ledger_entry, amount_cents: 10000, fee_cents: 250, net_cents: 9000)
        expect(entry).not_to be_valid
        expect(entry.errors[:net_cents]).to include('must equal amount_cents minus fee_cents (expected 9750, got 9000)')
      end

      it 'allows zero fee' do
        entry = build(:ledger_entry, :no_fee, amount_cents: 10000, fee_cents: 0, net_cents: 10000)
        expect(entry).to be_valid
      end
    end
  end

  describe 'associations' do
    it { should belong_to(:product) }
    it { should belong_to(:source) }
  end

  describe 'concerns' do
    describe 'Tenantable' do
      it 'includes Tenantable concern' do
        expect(LedgerEntry.ancestors).to include(Tenantable)
      end

      it 'validates presence of tenant_id' do
        expect(build(:ledger_entry, tenant_id: nil)).not_to be_valid
      end

      it 'provides .for_tenant scope' do
        tenant1_entry = create(:ledger_entry, tenant_id: 1)
        tenant2_entry = create(:ledger_entry, tenant_id: 2)

        results = LedgerEntry.for_tenant(1)
        expect(results).to include(tenant1_entry)
        expect(results).not_to include(tenant2_entry)
      end
    end
  end

  describe 'scopes' do
    let(:product_pms) { create(:product, :pms) }
    let(:product_res) { create(:product, :res) }
    let(:payment1) { create(:payment, product: product_pms) }
    let(:payment2) { create(:payment, product: product_res) }

    let!(:pms_debit) { create(:ledger_entry, :debit, product: product_pms, source: payment1, occurred_at: 2.days.ago) }
    let!(:pms_credit) { create(:ledger_entry, :credit, product: product_pms, source: payment1, occurred_at: 1.day.ago) }
    let!(:res_debit) { create(:ledger_entry, :debit, product: product_res, source: payment2, occurred_at: Time.current) }

    describe '.for_product' do
      it 'returns entries for specific product' do
        results = LedgerEntry.for_product(product_pms)
        expect(results).to include(pms_debit, pms_credit)
        expect(results).not_to include(res_debit)
      end
    end

    describe '.for_source' do
      it 'returns entries for specific source' do
        results = LedgerEntry.for_source(payment1)
        expect(results).to include(pms_debit, pms_credit)
        expect(results).not_to include(res_debit)
      end
    end

    describe '.debit' do
      it 'returns only debit entries' do
        results = LedgerEntry.debit
        expect(results).to include(pms_debit, res_debit)
        expect(results).not_to include(pms_credit)
      end
    end

    describe '.credit' do
      it 'returns only credit entries' do
        results = LedgerEntry.credit
        expect(results).to include(pms_credit)
        expect(results).not_to include(pms_debit, res_debit)
      end
    end

    describe '.occurred_between' do
      it 'returns entries within date range' do
        start_date = 3.days.ago
        end_date = 1.day.ago

        results = LedgerEntry.occurred_between(start_date, end_date)
        expect(results).to include(pms_debit, pms_credit)
        expect(results).not_to include(res_debit)
      end
    end

    describe '.recent' do
      it 'returns entries ordered by occurred_at descending' do
        results = LedgerEntry.recent.where(id: [ pms_debit.id, pms_credit.id, res_debit.id ])
        expect(results.first).to eq(res_debit)
        expect(results.second).to eq(pms_credit)
        expect(results.third).to eq(pms_debit)
      end
    end
  end

  describe 'instance methods' do
    describe '#debit?' do
      it 'returns true for debit entries' do
        entry = create(:ledger_entry, :debit)
        expect(entry.debit?).to be true
      end

      it 'returns false for credit entries' do
        entry = create(:ledger_entry, :credit)
        expect(entry.debit?).to be false
      end
    end

    describe '#credit?' do
      it 'returns true for credit entries' do
        entry = create(:ledger_entry, :credit)
        expect(entry.credit?).to be true
      end

      it 'returns false for debit entries' do
        entry = create(:ledger_entry, :debit)
        expect(entry.credit?).to be false
      end
    end

    describe '#has_fee?' do
      it 'returns true when fee_cents is greater than zero' do
        entry = create(:ledger_entry, fee_cents: 250)
        expect(entry.has_fee?).to be true
      end

      it 'returns false when fee_cents is zero' do
        entry = create(:ledger_entry, :no_fee)
        expect(entry.has_fee?).to be false
      end
    end
  end

  describe 'polymorphic source association' do
    it 'can associate with Payment' do
      payment = create(:payment)
      entry = create(:ledger_entry, source: payment)

      expect(entry.source).to eq(payment)
      expect(entry.source_type).to eq('Payment')
      expect(entry.source_id).to eq(payment.id)
    end

    it 'can associate with Subscription' do
      subscription = create(:subscription)
      entry = create(:ledger_entry, source: subscription)

      expect(entry.source).to eq(subscription)
      expect(entry.source_type).to eq('Subscription')
      expect(entry.source_id).to eq(subscription.id)
    end

    it 'can associate with Invoice' do
      invoice = create(:invoice)
      entry = create(:ledger_entry, source: invoice)

      expect(entry.source).to eq(invoice)
      expect(entry.source_type).to eq('Invoice')
      expect(entry.source_id).to eq(invoice.id)
    end
  end
end
