require 'rails_helper'

RSpec.describe ChargeType, type: :model do
  describe 'associations' do
    it { should have_many(:payments) }
  end

  describe 'validations' do
    subject { build(:charge_type) }

    it { should validate_presence_of(:code) }
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:category) }
    it { should validate_uniqueness_of(:code) }

    context 'category validation with CategoryValidator' do
      it 'accepts valid categories' do
        %w[one_time recurring installment].each do |category|
          charge_type = build(:charge_type, category: category)
          expect(charge_type).to be_valid
        end
      end

      it 'rejects invalid categories' do
        charge_type = build(:charge_type, category: 'invalid_category')
        expect(charge_type).not_to be_valid
        expect(charge_type.errors[:category]).to include(match(/must be one of/))
      end

      it 'normalizes category (case insensitive)' do
        charge_type = build(:charge_type, category: 'ONE_TIME')
        expect(charge_type).to be_valid
      end
    end
  end

  describe 'scopes' do
    let!(:one_time_type) { create(:charge_type, :one_time) }
    let!(:recurring_type) { create(:charge_type, :subscription_recurring) }
    let!(:installment_type) { create(:charge_type, :installment) }
    let!(:inactive_type) { create(:charge_type, code: "one_time_inactive", name: "Inactive One-time", category: "one_time", active: false) }

    describe '.one_time' do
      it 'returns only one-time charge types' do
        expect(ChargeType.one_time).to include(one_time_type)
        expect(ChargeType.one_time).not_to include(recurring_type, installment_type)
      end
    end

    describe '.recurring' do
      it 'returns only recurring charge types' do
        expect(ChargeType.recurring).to include(recurring_type)
        expect(ChargeType.recurring).not_to include(one_time_type, installment_type)
      end
    end

    describe '.installment' do
      it 'returns only installment charge types' do
        expect(ChargeType.installment).to include(installment_type)
        expect(ChargeType.installment).not_to include(one_time_type, recurring_type)
      end
    end

  end

  describe '#one_time?' do
    it 'returns true for one-time charge types' do
      charge_type = build(:charge_type, category: 'one_time')
      expect(charge_type.one_time?).to be true
    end

    it 'returns false for non-one-time charge types' do
      charge_type = build(:charge_type, category: 'recurring')
      expect(charge_type.one_time?).to be false
    end
  end

  describe '#recurring?' do
    it 'returns true for recurring charge types' do
      charge_type = build(:charge_type, category: 'recurring')
      expect(charge_type.recurring?).to be true
    end
  end

  describe '#installment?' do
    it 'returns true for installment charge types' do
      charge_type = build(:charge_type, category: 'installment')
      expect(charge_type.installment?).to be true
    end
  end

  describe '#requires_subscription?' do
    it 'returns true when requires_subscription is true' do
      charge_type = build(:charge_type, requires_subscription: true)
      expect(charge_type.requires_subscription?).to be true
    end

    it 'returns false when requires_subscription is false' do
      charge_type = build(:charge_type, requires_subscription: false)
      expect(charge_type.requires_subscription?).to be false
    end
  end

  describe '#to_s' do
    it 'returns the name' do
      charge_type = build(:charge_type, name: 'One-time Payment')
      expect(charge_type.to_s).to eq('One-time Payment')
    end
  end
end
