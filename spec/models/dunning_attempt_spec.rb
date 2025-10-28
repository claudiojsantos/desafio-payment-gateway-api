require 'rails_helper'

RSpec.describe DunningAttempt, type: :model do
  describe 'factory' do
    it 'has a valid factory' do
      expect(create(:dunning_attempt)).to be_valid
    end
  end

  describe 'validations' do
    subject { create(:dunning_attempt) }

    it { should validate_presence_of(:attempt_no) }
    it { should validate_presence_of(:scheduled_for) }
    it { should validate_presence_of(:status) }

    it { should validate_numericality_of(:attempt_no).is_greater_than(0).only_integer }

    it 'validates status is one of the allowed values' do
      expect(build(:dunning_attempt, status: 'pending')).to be_valid
      expect(build(:dunning_attempt, status: 'processing')).to be_valid
      expect(build(:dunning_attempt, status: 'completed')).to be_valid
      expect(build(:dunning_attempt, status: 'failed')).to be_valid
      expect(build(:dunning_attempt, status: 'canceled')).to be_valid
      expect(build(:dunning_attempt, status: 'invalid')).not_to be_valid
    end

    describe 'attempt_no uniqueness' do
      let(:subscription) { create(:subscription) }
      let(:invoice) { create(:invoice, subscription: subscription) }
      let!(:existing_attempt) do
        create(:dunning_attempt, subscription: subscription, invoice: invoice, attempt_no: 1)
      end

      it 'allows same attempt_no for different subscription' do
        other_subscription = create(:subscription)
        duplicate = build(:dunning_attempt,
          subscription: other_subscription,
          invoice: invoice,
          attempt_no: 1)
        expect(duplicate).to be_valid
      end

      it 'allows same attempt_no for different invoice' do
        other_invoice = create(:invoice, subscription: subscription)
        duplicate = build(:dunning_attempt,
          subscription: subscription,
          invoice: other_invoice,
          attempt_no: 1)
        expect(duplicate).to be_valid
      end

      it 'rejects duplicate attempt_no for same subscription and invoice' do
        duplicate = build(:dunning_attempt,
          subscription: subscription,
          invoice: invoice,
          attempt_no: 1)
        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:attempt_no]).to include('has already been taken')
      end
    end
  end

  describe 'associations' do
    it { should belong_to(:subscription) }
    it { should belong_to(:invoice) }
  end

  describe 'concerns' do
    describe 'StatusCheckable' do
      it 'includes StatusCheckable concern' do
        expect(DunningAttempt.ancestors).to include(StatusCheckable)
      end

      it 'generates status predicate methods' do
        pending_attempt = create(:dunning_attempt, :pending)
        expect(pending_attempt.pending?).to be true
        expect(pending_attempt.completed?).to be false

        completed_attempt = create(:dunning_attempt, :completed)
        expect(completed_attempt.completed?).to be true
        expect(completed_attempt.pending?).to be false
      end
    end
  end

  describe 'scopes' do
    let(:subscription1) { create(:subscription) }
    let(:subscription2) { create(:subscription) }
    let(:invoice1) { create(:invoice, subscription: subscription1) }
    let(:invoice2) { create(:invoice, subscription: subscription2) }

    let!(:pending_attempt) { create(:dunning_attempt, :pending, subscription: subscription1, invoice: invoice1) }
    let!(:processing_attempt) { create(:dunning_attempt, :processing, subscription: subscription1, invoice: invoice1, attempt_no: 2) }
    let!(:completed_attempt) { create(:dunning_attempt, :completed, subscription: subscription2, invoice: invoice2) }
    let!(:failed_attempt) { create(:dunning_attempt, :failed, subscription: subscription2, invoice: invoice2, attempt_no: 2) }
    let!(:canceled_attempt) { create(:dunning_attempt, :canceled, subscription: subscription1, invoice: invoice1, attempt_no: 3) }
    let!(:overdue_attempt) { create(:dunning_attempt, :overdue, subscription: subscription1, invoice: invoice1, attempt_no: 4) }

    describe '.for_subscription' do
      it 'returns attempts for specific subscription' do
        results = DunningAttempt.for_subscription(subscription1)
        expect(results).to include(pending_attempt, processing_attempt, canceled_attempt, overdue_attempt)
        expect(results).not_to include(completed_attempt, failed_attempt)
      end
    end

    describe '.for_invoice' do
      it 'returns attempts for specific invoice' do
        results = DunningAttempt.for_invoice(invoice1)
        expect(results).to include(pending_attempt, processing_attempt, canceled_attempt, overdue_attempt)
        expect(results).not_to include(completed_attempt, failed_attempt)
      end
    end

    describe '.pending' do
      it 'returns only pending attempts' do
        results = DunningAttempt.pending
        expect(results).to include(pending_attempt)
        expect(results).not_to include(processing_attempt, completed_attempt, failed_attempt, canceled_attempt)
      end
    end

    describe '.processing' do
      it 'returns only processing attempts' do
        results = DunningAttempt.processing
        expect(results).to include(processing_attempt)
        expect(results).not_to include(pending_attempt, completed_attempt, failed_attempt, canceled_attempt)
      end
    end

    describe '.completed' do
      it 'returns only completed attempts' do
        results = DunningAttempt.completed
        expect(results).to include(completed_attempt)
        expect(results).not_to include(pending_attempt, processing_attempt, failed_attempt, canceled_attempt)
      end
    end

    describe '.failed' do
      it 'returns only failed attempts' do
        results = DunningAttempt.failed
        expect(results).to include(failed_attempt)
        expect(results).not_to include(pending_attempt, processing_attempt, completed_attempt, canceled_attempt)
      end
    end

    describe '.canceled' do
      it 'returns only canceled attempts' do
        results = DunningAttempt.canceled
        expect(results).to include(canceled_attempt)
        expect(results).not_to include(pending_attempt, processing_attempt, completed_attempt, failed_attempt)
      end
    end

    describe '.scheduled_between' do
      it 'returns attempts scheduled within date range' do
        start_date = 1.day.from_now
        end_date = 5.days.from_now

        results = DunningAttempt.scheduled_between(start_date, end_date)
        expect(results).to include(pending_attempt)
        expect(results).not_to include(overdue_attempt)
      end
    end

    describe '.overdue' do
      it 'returns pending attempts scheduled in the past' do
        results = DunningAttempt.overdue
        expect(results).to include(overdue_attempt)
        expect(results).not_to include(pending_attempt, processing_attempt, completed_attempt)
      end
    end

    describe '.upcoming' do
      it 'returns pending attempts scheduled in the future' do
        results = DunningAttempt.upcoming
        expect(results).to include(pending_attempt)
        expect(results).not_to include(overdue_attempt, processing_attempt, completed_attempt)
      end
    end

    describe '.by_attempt_order' do
      it 'returns attempts ordered by attempt_no ascending' do
        results = DunningAttempt.for_subscription(subscription1).by_attempt_order
        expect(results.first).to eq(pending_attempt)
        expect(results.pluck(:attempt_no)).to eq([ 1, 2, 3, 4 ])
      end
    end
  end

  describe 'instance methods' do
    describe '#overdue?' do
      it 'returns true for pending attempts scheduled in the past' do
        attempt = create(:dunning_attempt, :overdue)
        expect(attempt.overdue?).to be true
      end

      it 'returns false for pending attempts scheduled in the future' do
        attempt = create(:dunning_attempt, :upcoming)
        expect(attempt.overdue?).to be false
      end

      it 'returns false for non-pending attempts even if in the past' do
        attempt = create(:dunning_attempt, :completed, scheduled_for: 2.days.ago)
        expect(attempt.overdue?).to be false
      end
    end

    describe '#upcoming?' do
      it 'returns true for pending attempts scheduled in the future' do
        attempt = create(:dunning_attempt, :upcoming)
        expect(attempt.upcoming?).to be true
      end

      it 'returns false for pending attempts scheduled in the past' do
        attempt = create(:dunning_attempt, :overdue)
        expect(attempt.upcoming?).to be false
      end

      it 'returns false for non-pending attempts even if in the future' do
        attempt = create(:dunning_attempt, :completed, scheduled_for: 2.days.from_now)
        expect(attempt.upcoming?).to be false
      end
    end

    describe '#finished?' do
      it 'returns true for completed attempts' do
        attempt = create(:dunning_attempt, :completed)
        expect(attempt.finished?).to be true
      end

      it 'returns true for failed attempts' do
        attempt = create(:dunning_attempt, :failed)
        expect(attempt.finished?).to be true
      end

      it 'returns true for canceled attempts' do
        attempt = create(:dunning_attempt, :canceled)
        expect(attempt.finished?).to be true
      end

      it 'returns false for pending attempts' do
        attempt = create(:dunning_attempt, :pending)
        expect(attempt.finished?).to be false
      end

      it 'returns false for processing attempts' do
        attempt = create(:dunning_attempt, :processing)
        expect(attempt.finished?).to be false
      end
    end
  end

  describe 'dunning attempt workflow' do
    it 'creates multiple attempts for same subscription and invoice' do
      subscription = create(:subscription)
      invoice = create(:invoice, subscription: subscription)

      attempt1 = create(:dunning_attempt, :first_attempt, subscription: subscription, invoice: invoice)
      attempt2 = create(:dunning_attempt, :second_attempt, subscription: subscription, invoice: invoice)
      attempt3 = create(:dunning_attempt, :third_attempt, subscription: subscription, invoice: invoice)

      expect(attempt1.attempt_no).to eq(1)
      expect(attempt2.attempt_no).to eq(2)
      expect(attempt3.attempt_no).to eq(3)

      attempts = DunningAttempt.for_invoice(invoice).by_attempt_order
      expect(attempts.count).to eq(3)
      expect(attempts.pluck(:attempt_no)).to eq([ 1, 2, 3 ])
    end
  end
end
