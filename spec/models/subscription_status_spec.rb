require 'rails_helper'

RSpec.describe SubscriptionStatus, type: :model do
  describe 'validations' do
    subject { create(:subscription_status) }

    it { should validate_presence_of(:code) }
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:category) }
    it { should validate_uniqueness_of(:code) }

    context 'category validation with CategoryValidator' do
      it 'accepts valid categories' do
        %w[pending active inactive suspended canceled].each do |category|
          status = build(:subscription_status, category: category)
          expect(status).to be_valid
        end
      end

      it 'rejects invalid categories' do
        status = build(:subscription_status, category: 'invalid_category')
        expect(status).not_to be_valid
        expect(status.errors[:category]).to include(match(/must be one of/))
      end
    end
  end

  describe 'scopes' do
    let!(:pending) { create(:subscription_status, code: 'pending', category: 'pending') }
    let!(:active) { create(:subscription_status, code: 'active', category: 'active', billable: true) }
    let!(:inactive) { create(:subscription_status, code: 'inactive', category: 'inactive', billable: false) }
    let!(:suspended) { create(:subscription_status, code: 'suspended', category: 'suspended', billable: false) }
    let!(:canceled) { create(:subscription_status, code: 'canceled', category: 'canceled', billable: false) }

    it 'filters by category' do
      expect(SubscriptionStatus.pending).to include(pending)
      expect(SubscriptionStatus.active).to include(active)
      expect(SubscriptionStatus.inactive).to include(inactive)
      expect(SubscriptionStatus.suspended).to include(suspended)
      expect(SubscriptionStatus.canceled).to include(canceled)
    end

    it 'filters by billable state' do
      expect(SubscriptionStatus.billable).to include(active)
      expect(SubscriptionStatus.billable).not_to include(inactive, suspended, canceled)
    end

    it 'filters by non-billable state' do
      expect(SubscriptionStatus.non_billable).to include(inactive, suspended, canceled)
      expect(SubscriptionStatus.non_billable).not_to include(active)
    end
  end

  describe '#pending?' do
    it 'returns true for pending status' do
      status = build(:subscription_status, category: 'pending')
      expect(status.pending?).to be true
    end
  end

  describe '#active?' do
    it 'returns true for active status' do
      status = build(:subscription_status, category: 'active')
      expect(status.active?).to be true
    end
  end

  describe '#inactive?' do
    it 'returns true for inactive status' do
      status = build(:subscription_status, category: 'inactive')
      expect(status.inactive?).to be true
    end
  end

  describe '#suspended?' do
    it 'returns true for suspended status' do
      status = build(:subscription_status, category: 'suspended')
      expect(status.suspended?).to be true
    end
  end

  describe '#canceled?' do
    it 'returns true for canceled status' do
      status = build(:subscription_status, category: 'canceled')
      expect(status.canceled?).to be true
    end
  end

  describe '#billable?' do
    it 'returns true when billable is true' do
      status = build(:subscription_status, billable: true)
      expect(status.billable?).to be true
    end
  end

  describe '#to_s' do
    it 'returns the name' do
      status = build(:subscription_status, name: 'Active')
      expect(status.to_s).to eq('Active')
    end
  end
end
