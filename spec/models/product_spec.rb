require 'rails_helper'

RSpec.describe Product, type: :model do
  describe "factory" do
    it "has a valid factory" do
      expect(build(:product)).to be_valid
    end

    it "creates valid products for all types" do
      expect(create(:product, :pms)).to be_valid
      expect(create(:product, :res)).to be_valid
      expect(create(:product, :chn)).to be_valid
    end
  end

  describe "associations" do
    it { should have_many(:plans).dependent(:restrict_with_error) }
    it { should have_many(:payments).dependent(:restrict_with_error) }
  end

  describe "validations" do
    subject { build(:product) }

    context "required fields" do
      it { should validate_presence_of(:code) }
      it { should validate_presence_of(:name) }
    end

    context "code validation" do
      it "validates uniqueness of code" do
        create(:product, :pms)
        # Use Product.new to bypass factory's find_or_create_by
        duplicate = Product.new(code: "PMS", name: "Duplicate Product")

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:code]).to be_present
      end

      it "accepts valid codes" do
        expect(build(:product, code: "PMS")).to be_valid
        expect(build(:product, code: "RES")).to be_valid
        expect(build(:product, code: "CHN")).to be_valid
      end

      it "rejects invalid codes" do
        product = build(:product, code: "INVALID")

        expect(product).not_to be_valid
        expect(product.errors[:code]).to include("must be PMS, RES, or CHN")
      end
    end

    context "name validation" do
      it "validates minimum length" do
        product = build(:product, name: "AB")

        expect(product).not_to be_valid
        expect(product.errors[:name]).to be_present
      end

      it "validates maximum length" do
        product = build(:product, name: "A" * 101)

        expect(product).not_to be_valid
        expect(product.errors[:name]).to be_present
      end

      it "accepts valid name length" do
        product = build(:product, name: "Valid Product Name")

        expect(product).to be_valid
      end
    end
  end

  describe "concerns" do
    describe "MetadataStorage" do
      let(:product) { create(:product) }

      it "sets metadata key" do
        product.set_metadata(:version, "2.0")
        expect(product.get_metadata(:version)).to eq("2.0")
      end

      it "merges multiple metadata keys" do
        product.merge_metadata!(features: [ "f1", "f2" ], version: "1.0")
        expect(product.get_metadata(:features)).to eq([ "f1", "f2" ])
        expect(product.get_metadata(:version)).to eq("1.0")
      end

      it "checks if metadata key exists" do
        product.set_metadata!(:active_users, 100)
        expect(product.metadata_key?(:active_users)).to be true
        expect(product.metadata_key?(:nonexistent)).to be false
      end
    end
  end

  describe "class methods" do
    before do
      create(:product, :pms)
      create(:product, :res)
      create(:product, :chn)
    end

    it "finds PMS product" do
      product = Product.pms
      expect(product).to be_present
      expect(product.code).to eq("PMS")
    end

    it "finds RES product" do
      product = Product.res
      expect(product).to be_present
      expect(product.code).to eq("RES")
    end

    it "finds CHN product" do
      product = Product.chn
      expect(product).to be_present
      expect(product.code).to eq("CHN")
    end
  end

  describe "instance methods" do
    describe "type checking" do
      let(:pms_product) { create(:product, :pms) }
      let(:res_product) { create(:product, :res) }
      let(:chn_product) { create(:product, :chn) }

      it "identifies PMS product" do
        expect(pms_product.pms?).to be true
        expect(pms_product.res?).to be false
        expect(pms_product.chn?).to be false
      end

      it "identifies RES product" do
        expect(res_product.res?).to be true
        expect(res_product.pms?).to be false
        expect(res_product.chn?).to be false
      end

      it "identifies CHN product" do
        expect(chn_product.chn?).to be true
        expect(chn_product.pms?).to be false
        expect(chn_product.res?).to be false
      end
    end

    describe "status methods" do
      it "checks if product is active" do
        active_product = create(:product, active: true)
        inactive_product = create(:product, active: false, code: "RES")

        expect(active_product.active?).to be true
        expect(active_product.inactive?).to be false

        expect(inactive_product.active?).to be false
        expect(inactive_product.inactive?).to be true
      end

      it "deactivates product" do
        product = create(:product, active: true)
        product.deactivate!

        expect(product.reload.active).to be false
      end

      it "reactivates product" do
        product = create(:product, active: false)
        product.reactivate!

        expect(product.reload.active).to be true
      end

      it "toggles active status" do
        product = create(:product, active: true)
        product.toggle_active!

        expect(product.reload.active).to be false

        product.toggle_active!
        expect(product.reload.active).to be true
      end
    end

    describe "#product_type" do
      it "returns full product type name" do
        expect(create(:product, :pms).product_type).to eq("Payment Management System")
        expect(create(:product, :res).product_type).to eq("Reservation System")
        expect(create(:product, :chn).product_type).to eq("Channel Manager")
      end
    end

    describe "#to_s" do
      it "returns product code and name" do
        product = create(:product, code: "PMS", name: "Payment System")
        expect(product.to_s).to eq("PMS - Payment System")
      end
    end

    describe "#has_plans?" do
      it "returns false when product has no plans" do
        product = create(:product)
        expect(product.has_plans?).to be false
      end

      it "returns true when product has plans" do
        product = create(:product)
        create(:plan, product: product)

        expect(product.has_plans?).to be true
      end
    end

    describe "#active_plans_count" do
      it "counts only active plans" do
        product = create(:product)
        create(:plan, product: product, active: true)
        create(:plan, product: product, active: true)
        create(:plan, product: product, active: false)

        expect(product.active_plans_count).to eq(2)
      end
    end

    describe "#can_be_deleted?" do
      it "returns true when product has no plans" do
        product = create(:product)
        expect(product.can_be_deleted?).to be true
      end

      it "returns false when product has plans" do
        product = create(:product)
        create(:plan, product: product)

        expect(product.can_be_deleted?).to be false
      end
    end
  end

  describe "scopes" do
    let!(:active_product) { create(:product, :pms, active: true) }
    let!(:inactive_product) { create(:product, :res, active: false) }

    it "filters active products" do
      results = Product.active
      expect(results).to include(active_product)
      expect(results).not_to include(inactive_product)
    end

    it "filters inactive products" do
      results = Product.inactive
      expect(results).to include(inactive_product)
      expect(results).not_to include(active_product)
    end

    it "filters by code" do
      results = Product.by_code("PMS")
      expect(results).to include(active_product)
      expect(results).not_to include(inactive_product)
    end

    it "searches by name, description, or code" do
      searchable = create(:product, code: "CHN", name: "Searchable Product", description: "Test description")

      expect(Product.search("Searchable")).to include(searchable)
      expect(Product.search("description")).to include(searchable)
      expect(Product.search("CHN")).to include(searchable)
    end
  end
end
