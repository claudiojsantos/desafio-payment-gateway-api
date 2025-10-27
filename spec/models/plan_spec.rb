require 'rails_helper'

RSpec.describe Plan, type: :model do
  describe "factory" do
    it "has a valid factory" do
      expect(build(:plan)).to be_valid
    end

    it "creates valid plan with different intervals" do
      expect(create(:plan, :daily)).to be_valid
      expect(create(:plan, :weekly)).to be_valid
      expect(create(:plan, :monthly)).to be_valid
      expect(create(:plan, :yearly)).to be_valid
    end
  end

  describe "associations" do
    it { should belong_to(:product) }
    it { should have_many(:subscriptions).dependent(:restrict_with_error) }
  end

  describe "validations" do
    subject { build(:plan) }

    context "required fields" do
      it { should validate_presence_of(:code) }
      it { should validate_presence_of(:amount_cents) }
      it { should validate_presence_of(:interval) }
      it { should validate_presence_of(:tenant_id) }
    end

    context "code uniqueness" do
      let(:product) { create(:product, :pms) }
      let!(:existing_plan) { create(:plan, code: "premium", tenant_id: 1, product: product, version: 1) }

      it "allows same code for different tenants" do
        plan = build(:plan, code: "premium", tenant_id: 2, product: product, version: 1)
        expect(plan).to be_valid
      end

      it "allows same code for different products" do
        other_product = create(:product, :res)
        plan = build(:plan, code: "premium", tenant_id: 1, product: other_product, version: 1)
        expect(plan).to be_valid
      end

      it "allows same code for different versions" do
        plan = build(:plan, code: "premium", tenant_id: 1, product: product, version: 2)
        expect(plan).to be_valid
      end

      it "rejects duplicate code within same tenant/product/version" do
        plan = build(:plan, code: "premium", tenant_id: 1, product: product, version: 1)
        expect(plan).not_to be_valid
        expect(plan.errors[:code]).to be_present
      end
    end

    context "amount_cents validation" do
      it "accepts valid amount" do
        plan = build(:plan, amount_cents: 9900)
        expect(plan).to be_valid
      end

      it "rejects amount below minimum (100 cents)" do
        plan = build(:plan, amount_cents: 50)
        expect(plan).not_to be_valid
        expect(plan.errors[:amount_cents]).to be_present
      end

      it "rejects zero amount" do
        plan = build(:plan, amount_cents: 0)
        expect(plan).not_to be_valid
      end

      it "rejects negative amount" do
        plan = build(:plan, amount_cents: -100)
        expect(plan).not_to be_valid
      end

      it "rejects non-numeric amount" do
        plan = build(:plan, amount_cents: "invalid")
        expect(plan).not_to be_valid
      end
    end

    context "interval validation" do
      it "accepts valid intervals" do
        expect(build(:plan, interval: "daily")).to be_valid
        expect(build(:plan, interval: "weekly")).to be_valid
        expect(build(:plan, interval: "monthly")).to be_valid
        expect(build(:plan, interval: "yearly")).to be_valid
      end

      it "rejects invalid interval" do
        plan = build(:plan, interval: "quarterly")
        expect(plan).not_to be_valid
        expect(plan.errors[:interval]).to be_present
      end

      it "normalizes interval to lowercase" do
        plan = create(:plan, interval: "MONTHLY")
        expect(plan.interval).to eq("monthly")
      end
    end
  end

  describe "concerns" do
    describe "Tenantable" do
      let(:product1) { create(:product, :pms) }
      let(:product2) { create(:product, :res) }
      let(:plan1) { create(:plan, tenant_id: 1, product: product1) }
      let(:plan2) { create(:plan, tenant_id: 2, product: product2) }

      it "filters by tenant" do
        results = Plan.for_tenant(1)
        expect(results).to include(plan1)
        expect(results).not_to include(plan2)
      end

      it "checks if belongs to tenant" do
        expect(plan1.belongs_to_tenant?(1)).to be true
        expect(plan1.belongs_to_tenant?(2)).to be false
      end
    end

    describe "MetadataStorage" do
      let(:plan) { create(:plan) }

      it "sets metadata key" do
        plan.set_metadata(:max_users, 10)
        expect(plan.get_metadata(:max_users)).to eq(10)
      end

      it "merges multiple metadata keys" do
        plan.merge_metadata!(features: [ "feature1", "feature2" ], max_users: 5)
        expect(plan.get_metadata(:features)).to eq([ "feature1", "feature2" ])
        expect(plan.get_metadata(:max_users)).to eq(5)
      end
    end

    describe "Versionable" do
      let(:product) { create(:product) }
      let(:plan_v1) { create(:plan, code: "premium", tenant_id: 1, product: product, version: 1, amount_cents: 9900) }

      it "creates new version with bump_version!" do
        plan_v2 = plan_v1.bump_version!(amount_cents: 12900)

        expect(plan_v2).to be_persisted
        expect(plan_v2.version).to eq(2)
        expect(plan_v2.amount_cents).to eq(12900)
        expect(plan_v2.code).to eq("premium")
      end

      it "identifies latest version" do
        plan_v2 = plan_v1.bump_version!

        expect(plan_v1.latest_version?).to be false
        expect(plan_v2.latest_version?).to be true
      end

      it "lists all versions" do
        plan_v2 = plan_v1.bump_version!
        plan_v3 = plan_v2.bump_version!

        expect(plan_v3.all_versions.count).to eq(3)
        expect(plan_v3.all_versions).to include(plan_v1, plan_v2, plan_v3)
      end

      it "navigates between versions" do
        plan_v2 = plan_v1.bump_version!
        plan_v3 = plan_v2.bump_version!

        expect(plan_v3.previous_version).to eq(plan_v2)
        expect(plan_v1.next_version).to eq(plan_v2)
      end

      it "returns current versions only" do
        plan_v2 = plan_v1.bump_version!

        current = Plan.current_versions
        current_ids = current.map(&:id)
        expect(current_ids).to include(plan_v2.id)
        expect(current_ids).not_to include(plan_v1.id)
      end
    end

    describe "IntervalQueries" do
      it "returns interval label" do
        daily_plan = create(:plan, :daily, code: "daily_plan")
        monthly_plan = create(:plan, :monthly, code: "monthly_plan")
        yearly_plan = create(:plan, :yearly, code: "yearly_plan")

        expect(daily_plan.interval_label).to eq("Daily")
        expect(monthly_plan.interval_label).to eq("Monthly")
        expect(yearly_plan.interval_label).to eq("Yearly")
      end
    end

    describe "PlanPricing" do
      it "formats amount with currency" do
        plan = create(:plan, amount_cents: 9900, interval: "monthly")
        expect(plan.amount_formatted).to eq("R$ 99.00")
      end
    end
  end

  describe "instance methods" do
    let(:plan) { create(:plan, code: "premium", amount_cents: 9900, interval: "monthly", version: 1) }

    describe "#to_s" do
      it "returns plan summary" do
        expect(plan.to_s).to eq("premium - R$ 99.00/monthly (v1)")
      end
    end

    describe "#display_name" do
      it "returns formatted display name" do
        expect(plan.display_name).to eq("Premium - R$ 99.00/Monthly")
      end
    end
  end

  describe "scopes" do
    let(:product1) { create(:product, :pms) }
    let(:product2) { create(:product, :res) }
    let!(:plan1) { create(:plan, product: product1) }
    let!(:plan2) { create(:plan, product: product2) }

    it "filters by product" do
      results = Plan.by_product(product1)
      expect(results).to include(plan1)
      expect(results).not_to include(plan2)
    end

    it "searches by code and metadata" do
      product3 = create(:product, :chn)
      searchable_plan = create(:plan, code: "searchable_code", product: product3)
      results = Plan.search("searchable")
      expect(results).to include(searchable_plan)
    end
  end
end
