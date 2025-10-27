require 'rails_helper'

RSpec.describe PaymentStatus, type: :model do
  describe 'validations' do
    subject { create(:payment_status) }

    it { should validate_presence_of(:code) }
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:category) }
    it { should validate_uniqueness_of(:code) }

    context 'category validation with CategoryValidator' do
      it 'accepts valid categories' do
        %w[pending success failed reversed].each do |category|
          status = build(:payment_status, category: category)
          expect(status).to be_valid
        end
      end

      it 'rejects invalid categories' do
        status = build(:payment_status, category: 'invalid_category')
        expect(status).not_to be_valid
        expect(status.errors[:category]).to include(match(/must be one of/))
      end
    end
  end

  describe 'scopes' do
    let!(:created) { create(:payment_status, code: 'created', category: 'pending') }
    let!(:paid) { create(:payment_status, code: 'paid', category: 'success', final_state: true) }
    let!(:failed) { create(:payment_status, code: 'failed', category: 'failed', final_state: true) }
    let!(:refunded) { create(:payment_status, code: 'refunded', category: 'reversed', final_state: true) }

    it 'filters by category' do
      expect(PaymentStatus.pending).to include(created)
      expect(PaymentStatus.success).to include(paid)
      expect(PaymentStatus.failed).to include(failed)
      expect(PaymentStatus.reversed).to include(refunded)
    end

    it 'filters by final state' do
      expect(PaymentStatus.final_states).to include(paid, failed, refunded)
      expect(PaymentStatus.final_states).not_to include(created)
    end

    it 'filters by transitional state' do
      expect(PaymentStatus.transitional_states).to include(created)
      expect(PaymentStatus.transitional_states).not_to include(paid)
    end
  end

  describe '#pending?' do
    it 'returns true for pending status' do
      status = build(:payment_status, category: 'pending')
      expect(status.pending?).to be true
    end
  end

  describe '#success?' do
    it 'returns true for success status' do
      status = build(:payment_status, category: 'success')
      expect(status.success?).to be true
    end
  end

  describe '#final?' do
    it 'returns true for final states' do
      status = build(:payment_status, final_state: true)
      expect(status.final?).to be true
    end
  end

  describe '#to_s' do
    it 'returns the name' do
      status = build(:payment_status, name: 'Paid')
      expect(status.to_s).to eq('Paid')
    end
  end
end
