require 'rails_helper'

RSpec.describe TransactionType, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:transaction_type)).to be_valid
    end
  end

  describe 'validations' do
    subject { create(:transaction_type) }

    it { should validate_presence_of(:code) }
    it { should validate_uniqueness_of(:code) }
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:direction) }

    context 'direction validation with CategoryValidator' do
      it 'accepts valid directions' do
        %w[debit credit].each do |direction|
          transaction_type = build(:transaction_type, direction: direction)
          expect(transaction_type).to be_valid
        end
      end

      it 'rejects invalid direction' do
        transaction_type = build(:transaction_type, direction: 'invalid_direction')
        expect(transaction_type).not_to be_valid
        expect(transaction_type.errors[:direction]).to include(match(/must be one of/))
      end
    end
  end

  describe 'concerns' do
    describe 'Statusable' do
      it 'includes Statusable concern' do
        expect(TransactionType.ancestors).to include(Statusable)
      end

      it 'provides to_s method returning name' do
        transaction_type = build(:transaction_type, name: 'Authorization')
        expect(transaction_type.to_s).to eq('Authorization')
      end
    end
  end

  describe 'scopes' do
    let!(:auth_type) { create(:transaction_type, :auth) }
    let!(:capture_type) { create(:transaction_type, :capture) }
    let!(:refund_type) { create(:transaction_type, :refund) }
    let!(:void_type) { create(:transaction_type, :void) }

    describe '.debit' do
      it 'returns only debit direction types' do
        results = TransactionType.debit
        expect(results).to include(auth_type, capture_type)
        expect(results).not_to include(refund_type, void_type)
      end
    end

    describe '.credit' do
      it 'returns only credit direction types' do
        results = TransactionType.credit
        expect(results).to include(refund_type, void_type)
        expect(results).not_to include(auth_type, capture_type)
      end
    end
  end

  describe 'instance methods' do
    describe 'direction check methods' do
      it '#debit? returns true for debit direction' do
        transaction_type = build(:transaction_type, :auth)
        expect(transaction_type.debit?).to be true
        expect(transaction_type.credit?).to be false
      end

      it '#credit? returns true for credit direction' do
        transaction_type = build(:transaction_type, :refund)
        expect(transaction_type.credit?).to be true
        expect(transaction_type.debit?).to be false
      end
    end
  end
end
