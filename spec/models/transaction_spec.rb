require 'rails_helper'

RSpec.describe Transaction, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(create(:transaction)).to be_valid
    end
  end

  describe 'associations' do
    it { should belong_to(:payment) }
    it { should belong_to(:product) }
  end

  describe 'validations' do
    subject { create(:transaction) }

    it { should validate_presence_of(:kind) }
    it { should validate_presence_of(:status) }

    context 'kind validation' do
      it 'accepts valid kinds' do
        %w[auth capture refund void].each do |kind|
          transaction = build(:transaction, kind: kind)
          expect(transaction).to be_valid
        end
      end

      it 'rejects invalid kind' do
        transaction = build(:transaction, kind: 'invalid_kind')
        expect(transaction).not_to be_valid
        expect(transaction.errors[:kind]).to be_present
      end
    end

    context 'status validation' do
      it 'accepts valid statuses' do
        %w[pending approved declined error canceled].each do |status|
          transaction = build(:transaction, status: status)
          expect(transaction).to be_valid
        end
      end

      it 'rejects invalid status' do
        transaction = build(:transaction, status: 'invalid_status')
        expect(transaction).not_to be_valid
        expect(transaction.errors[:status]).to be_present
      end
    end
  end

  describe 'concerns' do
    describe 'Tenantable' do
      let(:transaction1) { create(:transaction, tenant_id: 1) }
      let(:transaction2) { create(:transaction, tenant_id: 2) }

      it 'filters by tenant' do
        results = Transaction.for_tenant(1)
        expect(results).to include(transaction1)
        expect(results).not_to include(transaction2)
      end

      it 'checks if belongs to tenant' do
        expect(transaction1.belongs_to_tenant?(1)).to be true
        expect(transaction1.belongs_to_tenant?(2)).to be false
      end
    end

    describe 'GatewaySyncable' do
      let(:synced_transaction) { create(:transaction, :with_pagarme) }
      let(:unsynced_transaction) { create(:transaction) }

      it 'checks if synced with gateway' do
        expect(synced_transaction.synced_with_gateway?).to be true
        expect(unsynced_transaction.synced_with_gateway?).to be false
      end

      it 'returns gateway ID' do
        expect(synced_transaction.gateway_id).to be_present
        expect(unsynced_transaction.gateway_id).to be_nil
      end
    end
  end

  describe 'scopes' do
    let(:payment) { create(:payment) }
    let(:product) { create(:product, :pms) }

    describe '.for_payment' do
      it 'filters by payment' do
        transaction = create(:transaction, payment: payment)
        other_transaction = create(:transaction)

        results = Transaction.for_payment(payment)
        expect(results).to include(transaction)
        expect(results).not_to include(other_transaction)
      end
    end

    describe '.for_product' do
      it 'filters by product' do
        pms_product = create(:product, :pms)
        res_product = create(:product, :res)

        transaction = create(:transaction, product: pms_product)
        other_transaction = create(:transaction, product: res_product)

        results = Transaction.for_product(pms_product)
        expect(results).to include(transaction)
        expect(results).not_to include(other_transaction)
      end
    end

    describe 'kind scopes' do
      let!(:auth_transaction) { create(:transaction, :auth) }
      let!(:capture_transaction) { create(:transaction, :capture) }
      let!(:refund_transaction) { create(:transaction, :refund) }
      let!(:void_transaction) { create(:transaction, :void) }

      it '.auth returns only auth transactions' do
        expect(Transaction.auth).to include(auth_transaction)
        expect(Transaction.auth).not_to include(capture_transaction, refund_transaction, void_transaction)
      end

      it '.capture returns only capture transactions' do
        expect(Transaction.capture).to include(capture_transaction)
        expect(Transaction.capture).not_to include(auth_transaction, refund_transaction, void_transaction)
      end

      it '.refund returns only refund transactions' do
        expect(Transaction.refund).to include(refund_transaction)
        expect(Transaction.refund).not_to include(auth_transaction, capture_transaction, void_transaction)
      end

      it '.void returns only void transactions' do
        expect(Transaction.void).to include(void_transaction)
        expect(Transaction.void).not_to include(auth_transaction, capture_transaction, refund_transaction)
      end
    end
  end

  describe 'instance methods' do
    describe 'status check methods (from StatusCheckable)' do
      it '#pending? returns true for pending status' do
        transaction = build(:transaction, :pending)
        expect(transaction.pending?).to be true
      end

      it '#approved? returns true for approved status' do
        transaction = build(:transaction, :approved)
        expect(transaction.approved?).to be true
      end

      it '#declined? returns true for declined status' do
        transaction = build(:transaction, :declined)
        expect(transaction.declined?).to be true
      end

      it '#error? returns true for error status' do
        transaction = build(:transaction, :error)
        expect(transaction.error?).to be true
      end

      it '#canceled? returns true for canceled status' do
        transaction = build(:transaction, :canceled)
        expect(transaction.canceled?).to be true
      end
    end

    describe 'kind check methods' do
      it '#auth? returns true for auth kind' do
        transaction = build(:transaction, :auth)
        expect(transaction.auth?).to be true
        expect(transaction.capture?).to be false
      end

      it '#capture? returns true for capture kind' do
        transaction = build(:transaction, :capture)
        expect(transaction.capture?).to be true
        expect(transaction.auth?).to be false
      end

      it '#refund? returns true for refund kind' do
        transaction = build(:transaction, :refund)
        expect(transaction.refund?).to be true
        expect(transaction.auth?).to be false
      end

      it '#void? returns true for void kind' do
        transaction = build(:transaction, :void)
        expect(transaction.void?).to be true
        expect(transaction.auth?).to be false
      end
    end

    describe '#success?' do
      it 'returns true when approved' do
        transaction = build(:transaction, :approved)
        expect(transaction.success?).to be true
      end

      it 'returns false when not approved' do
        transaction = build(:transaction, :declined)
        expect(transaction.success?).to be false
      end
    end

    describe '#failed?' do
      it 'returns true when declined' do
        transaction = build(:transaction, :declined)
        expect(transaction.failed?).to be true
      end

      it 'returns true when error' do
        transaction = build(:transaction, :error)
        expect(transaction.failed?).to be true
      end

      it 'returns false when approved' do
        transaction = build(:transaction, :approved)
        expect(transaction.failed?).to be false
      end
    end
  end
end
