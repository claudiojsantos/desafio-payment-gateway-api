# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_10_27_175740) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "charge_types", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "category", null: false
    t.text "description"
    t.boolean "requires_subscription", default: false, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_charge_types_on_active"
    t.index ["category"], name: "index_charge_types_on_category"
    t.index ["code"], name: "index_charge_types_on_code", unique: true
    t.check_constraint "category::text = ANY (ARRAY['one_time'::character varying::text, 'recurring'::character varying::text, 'installment'::character varying::text])", name: "charge_types_category_valid"
  end

  create_table "consolidated_invoice_items", force: :cascade do |t|
    t.bigint "consolidated_invoice_id", null: false
    t.bigint "invoice_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["consolidated_invoice_id", "invoice_id"], name: "idx_consolidated_invoice_items_both"
    t.index ["consolidated_invoice_id"], name: "index_consolidated_invoice_items_on_consolidated_invoice_id"
    t.index ["invoice_id"], name: "idx_consolidated_invoice_items_invoice_unique", unique: true
    t.index ["invoice_id"], name: "index_consolidated_invoice_items_on_invoice_id"
  end

  create_table "consolidated_invoices", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "customer_id", null: false
    t.string "billable_context_type"
    t.bigint "billable_context_id"
    t.string "external_id", null: false
    t.bigint "total_amount_cents", null: false
    t.string "status", null: false
    t.date "due_date", null: false
    t.string "pagarme_charge_id"
    t.string "billing_period"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["billable_context_type", "billable_context_id"], name: "idx_consolidated_invoices_context"
    t.index ["billable_context_type", "billable_context_id"], name: "index_consolidated_invoices_on_billable_context"
    t.index ["customer_id"], name: "index_consolidated_invoices_on_customer_id"
    t.index ["pagarme_charge_id"], name: "index_consolidated_invoices_on_pagarme_charge_id", unique: true, where: "(pagarme_charge_id IS NOT NULL)"
    t.index ["tenant_id", "customer_id", "billing_period"], name: "idx_consolidated_invoices_tenant_customer_period"
    t.index ["tenant_id", "external_id"], name: "idx_consolidated_invoices_tenant_external", unique: true
    t.index ["tenant_id", "status"], name: "idx_consolidated_invoices_tenant_status"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'paid'::character varying::text, 'failed'::character varying::text, 'canceled'::character varying::text, 'void'::character varying::text])", name: "consolidated_invoices_status_valid"
    t.check_constraint "total_amount_cents > 0", name: "consolidated_invoices_amount_positive"
  end

  create_table "customers", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.string "external_ref", null: false
    t.string "gateway_provider", default: "pagarme", null: false
    t.string "gateway_customer_id"
    t.string "email", null: false
    t.string "name", null: false
    t.string "doc_number", null: false
    t.string "phone"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["gateway_customer_id"], name: "idx_customers_gateway_customer_id", unique: true, where: "(gateway_customer_id IS NOT NULL)"
    t.index ["tenant_id", "doc_number"], name: "idx_customers_tenant_doc", unique: true
    t.index ["tenant_id", "email"], name: "idx_customers_tenant_email", unique: true
    t.index ["tenant_id", "external_ref"], name: "idx_customers_tenant_external", unique: true
    t.index ["tenant_id", "gateway_provider"], name: "idx_customers_tenant_gateway"
    t.check_constraint "email::text ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'::text", name: "customers_email_format"
    t.check_constraint "gateway_provider::text = ANY (ARRAY['pagarme'::character varying::text, 'stripe'::character varying::text, 'adyen'::character varying::text, 'mercadopago'::character varying::text])", name: "customers_gateway_provider_valid"
    t.check_constraint "length(doc_number::text) >= 11", name: "customers_doc_number_length"
  end

  create_table "dunning_attempts", force: :cascade do |t|
    t.bigint "subscription_id", null: false
    t.bigint "invoice_id", null: false
    t.integer "attempt_no", null: false
    t.datetime "scheduled_for", null: false
    t.string "status", null: false
    t.string "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invoice_id"], name: "index_dunning_attempts_on_invoice_id"
    t.index ["status", "scheduled_for"], name: "idx_dunning_attempts_status_scheduled"
    t.index ["subscription_id", "invoice_id", "attempt_no"], name: "idx_dunning_attempts_sub_inv_attempt", unique: true
    t.index ["subscription_id"], name: "index_dunning_attempts_on_subscription_id"
    t.check_constraint "attempt_no > 0", name: "dunning_attempts_attempt_no_positive"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'processing'::character varying::text, 'completed'::character varying::text, 'failed'::character varying::text, 'canceled'::character varying::text])", name: "dunning_attempts_status_valid"
  end

  create_table "gateway_status_mappings", force: :cascade do |t|
    t.string "gateway_provider", null: false
    t.string "entity_type", null: false
    t.string "gateway_status", null: false
    t.string "canonical_status", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["entity_type", "canonical_status"], name: "idx_gateway_mappings_entity_canonical"
    t.index ["gateway_provider", "entity_type", "gateway_status"], name: "idx_gateway_mappings_provider_entity_status", unique: true
    t.check_constraint "entity_type::text = ANY (ARRAY['Payment'::character varying::text, 'Subscription'::character varying::text, 'Invoice'::character varying::text, 'Transaction'::character varying::text])", name: "gateway_status_mappings_entity_type_valid"
    t.check_constraint "gateway_provider::text = ANY (ARRAY['pagarme'::character varying::text, 'stripe'::character varying::text, 'adyen'::character varying::text, 'mercadopago'::character varying::text])", name: "gateway_status_mappings_provider_valid"
  end

  create_table "invoice_statuses", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "category", null: false
    t.text "description"
    t.boolean "payable", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_invoice_statuses_on_category"
    t.index ["code"], name: "index_invoice_statuses_on_code", unique: true
    t.check_constraint "category::text = ANY (ARRAY['open'::character varying::text, 'closed'::character varying::text, 'canceled'::character varying::text])", name: "invoice_statuses_category_valid"
  end

  create_table "invoices", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "product_id", null: false
    t.string "external_id", null: false
    t.bigint "customer_id", null: false
    t.bigint "subscription_id", null: false
    t.bigint "amount_cents", null: false
    t.string "status", null: false
    t.date "due_date", null: false
    t.string "pagarme_charge_id"
    t.string "billing_period"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "consolidated_invoice_id"
    t.index ["consolidated_invoice_id"], name: "index_invoices_on_consolidated_invoice_id"
    t.index ["customer_id"], name: "index_invoices_on_customer_id"
    t.index ["pagarme_charge_id"], name: "index_invoices_on_pagarme_charge_id", unique: true, where: "(pagarme_charge_id IS NOT NULL)"
    t.index ["product_id"], name: "index_invoices_on_product_id"
    t.index ["subscription_id"], name: "index_invoices_on_subscription_id"
    t.index ["tenant_id", "product_id", "billing_period"], name: "idx_invoices_tenant_product_billing_period"
    t.index ["tenant_id", "product_id", "due_date"], name: "idx_invoices_tenant_product_due_date"
    t.index ["tenant_id", "product_id", "external_id"], name: "idx_invoices_tenant_product_external", unique: true
    t.index ["tenant_id", "product_id", "status"], name: "idx_invoices_tenant_product_status"
    t.check_constraint "amount_cents > 0", name: "invoices_amount_cents_positive"
    t.check_constraint "due_date >= (CURRENT_DATE - 'P1Y'::interval)", name: "invoices_due_date_not_too_old"
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying::text, 'pending'::character varying::text, 'paid'::character varying::text, 'canceled'::character varying::text, 'overdue'::character varying::text])", name: "invoices_status_valid"
  end

  create_table "ledger_entries", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "product_id", null: false
    t.string "source_type", null: false
    t.bigint "source_id", null: false
    t.bigint "amount_cents", null: false
    t.bigint "fee_cents", default: 0, null: false
    t.bigint "net_cents", null: false
    t.string "direction", null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_ledger_entries_on_product_id"
    t.index ["source_type", "source_id"], name: "idx_ledger_entries_source"
    t.index ["tenant_id", "product_id", "direction"], name: "idx_ledger_entries_tenant_product_direction"
    t.index ["tenant_id", "product_id", "occurred_at"], name: "idx_ledger_entries_tenant_product_occurred"
    t.check_constraint "amount_cents > 0", name: "ledger_entries_amount_cents_positive"
    t.check_constraint "direction::text = ANY (ARRAY['debit'::character varying::text, 'credit'::character varying::text])", name: "ledger_entries_direction_valid"
    t.check_constraint "fee_cents >= 0", name: "ledger_entries_fee_cents_non_negative"
    t.check_constraint "net_cents = (amount_cents - fee_cents)", name: "ledger_entries_net_calculation"
  end

  create_table "payment_methods", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "customer_id", null: false
    t.string "gateway_provider", default: "pagarme", null: false
    t.string "gateway_token"
    t.string "brand"
    t.string "last4"
    t.integer "exp_month"
    t.integer "exp_year"
    t.boolean "default", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id", "default"], name: "idx_payment_methods_customer_default", where: "(\"default\" = true)"
    t.index ["customer_id", "gateway_provider"], name: "idx_payment_methods_customer_gateway"
    t.index ["customer_id"], name: "index_payment_methods_on_customer_id"
    t.index ["gateway_token"], name: "idx_payment_methods_gateway_token", unique: true, where: "(gateway_token IS NOT NULL)"
    t.index ["tenant_id", "customer_id"], name: "idx_payment_methods_tenant_customer"
    t.check_constraint "exp_month >= 1 AND exp_month <= 12", name: "payment_methods_exp_month_valid"
    t.check_constraint "exp_year::numeric >= EXTRACT(year FROM CURRENT_DATE)", name: "payment_methods_exp_year_valid"
    t.check_constraint "gateway_provider::text = ANY (ARRAY['pagarme'::character varying::text, 'stripe'::character varying::text, 'adyen'::character varying::text, 'mercadopago'::character varying::text])", name: "payment_methods_gateway_provider_valid"
    t.check_constraint "length(last4::text) = 4", name: "payment_methods_last4_length"
  end

  create_table "payment_statuses", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "category", null: false
    t.text "description"
    t.boolean "final_state", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_payment_statuses_on_category"
    t.index ["code"], name: "index_payment_statuses_on_code", unique: true
    t.check_constraint "category::text = ANY (ARRAY['pending'::character varying::text, 'success'::character varying::text, 'failed'::character varying::text, 'reversed'::character varying::text])", name: "payment_statuses_category_valid"
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "product_id", null: false
    t.string "external_id", null: false
    t.bigint "customer_id", null: false
    t.bigint "payment_method_id"
    t.string "gateway_provider", default: "pagarme", null: false
    t.bigint "amount_cents", null: false
    t.string "currency", default: "BRL", null: false
    t.string "status", null: false
    t.string "gateway_charge_id"
    t.jsonb "gateway_response", default: {}
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "charge_type_id"
    t.index ["charge_type_id"], name: "index_payments_on_charge_type_id"
    t.index ["customer_id"], name: "index_payments_on_customer_id"
    t.index ["gateway_charge_id"], name: "index_payments_on_gateway_charge_id", unique: true, where: "(gateway_charge_id IS NOT NULL)"
    t.index ["payment_method_id"], name: "index_payments_on_payment_method_id"
    t.index ["product_id"], name: "index_payments_on_product_id"
    t.index ["tenant_id", "charge_type_id"], name: "idx_payments_tenant_charge_type"
    t.index ["tenant_id", "gateway_provider", "status"], name: "idx_payments_tenant_gateway_status"
    t.index ["tenant_id", "product_id", "created_at"], name: "idx_payments_tenant_product_created"
    t.index ["tenant_id", "product_id", "external_id"], name: "idx_payments_tenant_product_external", unique: true
    t.index ["tenant_id", "product_id", "status"], name: "idx_payments_tenant_product_status"
    t.check_constraint "amount_cents > 0", name: "payments_amount_cents_positive"
    t.check_constraint "currency::text = ANY (ARRAY['BRL'::character varying::text, 'USD'::character varying::text, 'EUR'::character varying::text])", name: "payments_currency_valid"
    t.check_constraint "gateway_provider::text = ANY (ARRAY['pagarme'::character varying::text, 'stripe'::character varying::text, 'adyen'::character varying::text, 'mercadopago'::character varying::text])", name: "payments_gateway_provider_valid"
    t.check_constraint "status::text = ANY (ARRAY['created'::character varying::text, 'processing'::character varying::text, 'authorized'::character varying::text, 'paid'::character varying::text, 'failed'::character varying::text, 'refunded'::character varying::text, 'canceled'::character varying::text])", name: "payments_status_valid"
  end

  create_table "plans", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "product_id", null: false
    t.string "code", null: false
    t.integer "version", default: 1, null: false
    t.bigint "amount_cents", null: false
    t.string "interval", null: false
    t.jsonb "metadata", default: {}
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_plans_on_product_id"
    t.index ["tenant_id", "product_id", "active"], name: "idx_plans_tenant_product_active"
    t.index ["tenant_id", "product_id", "code", "version"], name: "idx_plans_tenant_product_code_version", unique: true
    t.check_constraint "\"interval\"::text = ANY (ARRAY['daily'::character varying::text, 'weekly'::character varying::text, 'monthly'::character varying::text, 'yearly'::character varying::text])", name: "plans_interval_valid"
    t.check_constraint "amount_cents > 0", name: "plans_amount_cents_positive"
    t.check_constraint "version > 0", name: "plans_version_positive"
  end

  create_table "products", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.text "description"
    t.boolean "active", default: true, null: false
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_products_on_active"
    t.index ["code"], name: "index_products_on_code", unique: true
    t.check_constraint "code::text = ANY (ARRAY['PMS'::character varying::text, 'RES'::character varying::text, 'CHN'::character varying::text])", name: "products_code_valid"
  end

  create_table "subscription_statuses", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "category", null: false
    t.text "description"
    t.boolean "billable", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_subscription_statuses_on_category"
    t.index ["code"], name: "index_subscription_statuses_on_code", unique: true
    t.check_constraint "category::text = ANY (ARRAY['pending'::character varying::text, 'active'::character varying::text, 'inactive'::character varying::text, 'suspended'::character varying::text, 'canceled'::character varying::text])", name: "subscription_statuses_category_valid"
  end

  create_table "subscriptions", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "product_id", null: false
    t.string "external_id", null: false
    t.bigint "customer_id", null: false
    t.bigint "plan_id", null: false
    t.string "gateway_provider", default: "pagarme", null: false
    t.string "status", null: false
    t.string "gateway_subscription_id"
    t.datetime "current_period_start"
    t.datetime "current_period_end"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id"], name: "index_subscriptions_on_customer_id"
    t.index ["gateway_subscription_id"], name: "idx_subscriptions_gateway_subscription_id", unique: true, where: "(gateway_subscription_id IS NOT NULL)"
    t.index ["plan_id"], name: "index_subscriptions_on_plan_id"
    t.index ["product_id"], name: "index_subscriptions_on_product_id"
    t.index ["tenant_id", "gateway_provider", "status"], name: "idx_subscriptions_tenant_gateway_status"
    t.index ["tenant_id", "product_id", "external_id"], name: "idx_subscriptions_tenant_product_external", unique: true
    t.index ["tenant_id", "product_id", "status"], name: "idx_subscriptions_tenant_product_status"
    t.check_constraint "current_period_end IS NULL OR current_period_start IS NULL OR current_period_end > current_period_start", name: "subscriptions_period_dates_valid"
    t.check_constraint "gateway_provider::text = ANY (ARRAY['pagarme'::character varying::text, 'stripe'::character varying::text, 'adyen'::character varying::text, 'mercadopago'::character varying::text])", name: "subscriptions_gateway_provider_valid"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'active'::character varying::text, 'inactive'::character varying::text, 'suspended'::character varying::text, 'canceled'::character varying::text])", name: "subscriptions_status_valid"
  end

  create_table "transaction_types", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "direction", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_transaction_types_on_code", unique: true
    t.check_constraint "direction::text = ANY (ARRAY['debit'::character varying::text, 'credit'::character varying::text])", name: "transaction_types_direction_valid"
  end

  create_table "transactions", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "product_id", null: false
    t.bigint "payment_id", null: false
    t.string "kind", null: false
    t.string "status", null: false
    t.string "pagarme_tx_id"
    t.jsonb "raw", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pagarme_tx_id"], name: "index_transactions_on_pagarme_tx_id", unique: true, where: "(pagarme_tx_id IS NOT NULL)"
    t.index ["payment_id"], name: "index_transactions_on_payment_id"
    t.index ["product_id"], name: "index_transactions_on_product_id"
    t.index ["tenant_id", "product_id", "kind"], name: "idx_transactions_tenant_product_kind"
    t.index ["tenant_id", "product_id", "payment_id"], name: "idx_transactions_tenant_product_payment"
    t.check_constraint "kind::text = ANY (ARRAY['auth'::character varying::text, 'capture'::character varying::text, 'refund'::character varying::text, 'void'::character varying::text])", name: "transactions_kind_valid"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'approved'::character varying::text, 'declined'::character varying::text, 'error'::character varying::text, 'canceled'::character varying::text])", name: "transactions_status_valid"
  end

  create_table "webhook_events", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "product_id", null: false
    t.string "kind", null: false
    t.string "signature"
    t.jsonb "payload", default: {}, null: false
    t.datetime "processed_at"
    t.string "idempotency_key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_webhook_events_on_product_id"
    t.index ["tenant_id", "product_id", "idempotency_key"], name: "idx_webhook_events_tenant_product_idem", unique: true
    t.index ["tenant_id", "product_id", "kind"], name: "idx_webhook_events_tenant_product_kind"
    t.index ["tenant_id", "product_id", "processed_at"], name: "idx_webhook_events_tenant_product_processed"
  end

  add_foreign_key "consolidated_invoice_items", "consolidated_invoices"
  add_foreign_key "consolidated_invoice_items", "invoices"
  add_foreign_key "consolidated_invoices", "customers"
  add_foreign_key "dunning_attempts", "invoices"
  add_foreign_key "dunning_attempts", "subscriptions"
  add_foreign_key "invoices", "consolidated_invoices"
  add_foreign_key "invoices", "customers"
  add_foreign_key "invoices", "products"
  add_foreign_key "invoices", "subscriptions"
  add_foreign_key "ledger_entries", "products"
  add_foreign_key "payment_methods", "customers"
  add_foreign_key "payments", "charge_types"
  add_foreign_key "payments", "customers"
  add_foreign_key "payments", "payment_methods"
  add_foreign_key "payments", "products"
  add_foreign_key "plans", "products"
  add_foreign_key "subscriptions", "customers"
  add_foreign_key "subscriptions", "plans"
  add_foreign_key "subscriptions", "products"
  add_foreign_key "transactions", "payments"
  add_foreign_key "transactions", "products"
  add_foreign_key "webhook_events", "products"
end
