require 'rails_helper'

RSpec.describe Customer, type: :model do
  describe "factory" do
    it "has a valid factory" do
      expect(build(:customer)).to be_valid
    end

    it "creates valid customer with CPF" do
      expect(create(:customer, :with_cpf)).to be_valid
    end

    it "creates valid customer with CNPJ" do
      expect(create(:customer, :with_cnpj)).to be_valid
    end
  end

  describe "associations" do
    it { should have_many(:subscriptions).dependent(:restrict_with_error) }
    it { should have_many(:payment_methods).dependent(:destroy) }
    it { should have_many(:payments).dependent(:restrict_with_error) }
  end

  describe "validations" do
    subject { build(:customer) }

    context "required fields" do
      it { should validate_presence_of(:email) }
      it { should validate_presence_of(:doc_number) }
      it { should validate_presence_of(:gateway_provider) }
      it { should validate_presence_of(:tenant_id) }
    end

    context "email validation" do
      it "accepts valid email" do
        customer = build(:customer, email: "valid@test.com")
        expect(customer).to be_valid
      end

      it "rejects invalid email format" do
        customer = build(:customer, email: "invalid-email")
        expect(customer).not_to be_valid
        expect(customer.errors[:email]).to be_present
      end

      it "rejects disposable email" do
        customer = build(:customer, email: "test@tempmail.com")
        expect(customer).not_to be_valid
        expect(customer.errors[:email]).to include("cannot be from a disposable email provider")
      end

      it "normalizes email to lowercase" do
        customer = create(:customer, email: "  TEST@Example.COM  ")
        expect(customer.email).to eq("test@example.com")
      end
    end

    context "document validation" do
      it "accepts valid CPF" do
        customer = build(:customer, doc_number: "12345678909")
        expect(customer).to be_valid
      end

      it "accepts valid CNPJ" do
        customer = build(:customer, doc_number: "11222333000181")
        expect(customer).to be_valid
      end

      it "rejects CPF with all identical digits" do
        customer = build(:customer, doc_number: "11111111111")
        expect(customer).not_to be_valid
        expect(customer.errors[:doc_number]).to be_present
      end

      it "rejects invalid CPF checksum" do
        customer = build(:customer, doc_number: "12345678901")
        expect(customer).not_to be_valid
      end

      it "normalizes document number (removes formatting)" do
        customer = create(:customer, doc_number: "123.456.789-09")
        expect(customer.doc_number).to eq("12345678909")
      end
    end

    context "phone validation" do
      it "accepts valid E.164 phone" do
        customer = build(:customer, phone: "+5511999887766")
        expect(customer).to be_valid
      end

      it "accepts blank phone" do
        customer = build(:customer, phone: nil)
        expect(customer).to be_valid
      end

      it "rejects invalid phone format" do
        customer = build(:customer, phone: "invalid")
        expect(customer).not_to be_valid
        expect(customer.errors[:phone]).to be_present
      end

      it "normalizes phone to E.164 format" do
        customer = create(:customer, phone: "+55 (11) 99988-7766")
        expect(customer.phone).to match(/^\+55/)
        expect(customer.phone).not_to include("(")
        expect(customer.phone).not_to include(")")
        expect(customer.phone).not_to include(" ")
      end
    end

    context "gateway provider validation" do
      it "accepts pagarme" do
        expect(build(:customer, gateway_provider: "pagarme")).to be_valid
      end

      it "accepts stripe" do
        expect(build(:customer, gateway_provider: "stripe")).to be_valid
      end

      it "accepts adyen" do
        expect(build(:customer, gateway_provider: "adyen")).to be_valid
      end

      it "accepts mercadopago" do
        expect(build(:customer, gateway_provider: "mercadopago")).to be_valid
      end

      it "rejects unsupported gateway" do
        customer = build(:customer, gateway_provider: "paypal")
        expect(customer).not_to be_valid
        expect(customer.errors[:gateway_provider]).to be_present
      end
    end
  end

  describe "concerns" do
    describe "Tenantable" do
      let(:customer1) { create(:customer, tenant_id: 1) }
      let(:customer2) { create(:customer, tenant_id: 2) }

      it "filters by tenant" do
        results = Customer.for_tenant(1)
        expect(results).to include(customer1)
        expect(results).not_to include(customer2)
      end

      it "checks if belongs to tenant" do
        expect(customer1.belongs_to_tenant?(1)).to be true
        expect(customer1.belongs_to_tenant?(2)).to be false
      end
    end

    describe "GatewaySyncable" do
      let(:pagarme_customer) { create(:customer, :pagarme) }
      let(:stripe_customer) { create(:customer, :stripe) }
      let(:unsynced_customer) { create(:customer, :unsynced) }

      it "identifies synced customers" do
        synced = Customer.synced
        expect(synced).to include(pagarme_customer)
        expect(synced).not_to include(unsynced_customer)
      end

      it "identifies gateway type" do
        expect(pagarme_customer.pagarme?).to be true
        expect(pagarme_customer.stripe?).to be false
        expect(stripe_customer.stripe?).to be true
      end

      it "returns gateway name" do
        expect(pagarme_customer.gateway_name).to eq("Pagar.me")
        expect(stripe_customer.gateway_name).to eq("Stripe")
      end

      it "checks if synced with gateway" do
        expect(pagarme_customer.synced_with_gateway?).to be true
        expect(unsynced_customer.synced_with_gateway?).to be false
      end
    end

    describe "BrazilianDocument" do
      let(:cpf_customer) { create(:customer, doc_number: "12345678909") }
      let(:cnpj_customer) { create(:customer, doc_number: "11222333000181") }

      it "identifies CPF holders" do
        expect(cpf_customer.cpf?).to be true
        expect(cpf_customer.cnpj?).to be false
        expect(cpf_customer.individual?).to be true
      end

      it "identifies CNPJ holders" do
        expect(cnpj_customer.cnpj?).to be true
        expect(cnpj_customer.cpf?).to be false
        expect(cnpj_customer.company?).to be true
      end

      it "returns document type" do
        expect(cpf_customer.document_type).to eq(:cpf)
        expect(cnpj_customer.document_type).to eq(:cnpj)
      end

      it "masks document number" do
        expect(cpf_customer.masked_doc_number).to eq("123.***.***-09")
      end

      it "formats document number" do
        expect(cpf_customer.formatted_doc_number).to eq("123.456.789-09")
        expect(cnpj_customer.formatted_doc_number).to eq("11.222.333/0001-81")
      end
    end

    describe "MetadataStorage" do
      let(:customer) { create(:customer) }

      it "sets metadata key" do
        customer.set_metadata(:source, "website")
        expect(customer.get_metadata(:source)).to eq("website")
      end

      it "merges multiple metadata keys" do
        customer.merge_metadata(utm_source: "google", utm_medium: "cpc")
        expect(customer.get_metadata(:utm_source)).to eq("google")
        expect(customer.get_metadata(:utm_medium)).to eq("cpc")
      end

      it "checks if metadata key exists" do
        customer.set_metadata!(:campaign, "summer2024")
        expect(customer.metadata_key?(:campaign)).to be true
        expect(customer.metadata_key?(:nonexistent)).to be false
      end

      it "deletes metadata key" do
        customer.set_metadata!(:temp, "value")
        customer.delete_metadata(:temp)
        customer.save!
        expect(customer.metadata_key?(:temp)).to be false
      end

      it "returns all metadata keys" do
        customer.merge_metadata!(key1: "v1", key2: "v2")
        expect(customer.metadata_keys).to include("key1", "key2")
      end
    end
  end

  describe "instance methods" do
    let(:customer) { create(:customer) }

    describe "#to_s" do
      it "returns customer name and email" do
        expect(customer.to_s).to eq("#{customer.name} (#{customer.email})")
      end
    end

    describe "#active_subscriptions?" do
      it "returns false when no active subscriptions" do
        expect(customer.active_subscriptions?).to be false
      end

      # TODO: Add test with active subscription when Subscription factory is ready
    end

    describe "#default_payment_method" do
      it "returns nil when no payment methods" do
        expect(customer.default_payment_method).to be_nil
      end

      # TODO: Add test with payment method when PaymentMethod factory is ready
    end

    describe "#has_payment_methods?" do
      it "returns false when no payment methods" do
        expect(customer.has_payment_methods?).to be false
      end

      # TODO: Add test with payment methods when PaymentMethod factory is ready
    end
  end

  describe "scopes" do
    let!(:pagarme_customer) { create(:customer, gateway_provider: "pagarme", gateway_customer_id: "cus_pagarme", tenant_id: 1) }
    let!(:stripe_customer) { create(:customer, gateway_provider: "stripe", gateway_customer_id: "cus_stripe", tenant_id: 1) }
    let!(:adyen_customer) { create(:customer, gateway_provider: "adyen", gateway_customer_id: "cus_adyen", tenant_id: 1) }
    let!(:unsynced_customer) { create(:customer, gateway_provider: "mercadopago", gateway_customer_id: nil, tenant_id: 1) }

    it "filters by gateway" do
      pagarme_customers = Customer.where(id: [ pagarme_customer.id, stripe_customer.id, adyen_customer.id, unsynced_customer.id ]).pagarme_gateway
      stripe_customers = Customer.where(id: [ pagarme_customer.id, stripe_customer.id, adyen_customer.id, unsynced_customer.id ]).stripe_gateway
      adyen_customers = Customer.where(id: [ pagarme_customer.id, stripe_customer.id, adyen_customer.id, unsynced_customer.id ]).adyen_gateway

      expect(pagarme_customers.count).to eq(1)
      expect(stripe_customers.count).to eq(1)
      expect(adyen_customers.count).to eq(1)
    end

    it "finds synced customers" do
      synced = Customer.where(id: [ pagarme_customer.id, stripe_customer.id, adyen_customer.id, unsynced_customer.id ]).synced
      expect(synced.count).to eq(3)
    end

    it "finds unsynced customers" do
      unsynced = Customer.where(id: [ pagarme_customer.id, stripe_customer.id, adyen_customer.id, unsynced_customer.id ]).unsynced
      expect(unsynced.count).to eq(1)
    end

    it "filters CPF holders" do
      cpf_customer = create(:customer, :with_cpf)
      cnpj_customer = create(:customer, :with_cnpj)

      cpf_holders = Customer.where(id: [ cpf_customer.id, cnpj_customer.id ]).cpf_holders
      expect(cpf_holders.count).to eq(1)
      expect(cpf_holders).to include(cpf_customer)
    end
  end
end
