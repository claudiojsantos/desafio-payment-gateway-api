# Seeds for Payment Gateway API
# This file is idempotent and can be run multiple times safely
#
# Usage:
#   rails db:seed                    # Run all seeds
#   rails db:seed SEED_ENV=minimal   # Only essential data
#   rails db:seed SEED_ENV=demo      # Full demo data with examples
#
# Note: Status tables (payment_statuses, subscription_statuses, etc) are seeded via migrations

puts "🌱 Starting seeds for Payment Gateway API..."
puts "Environment: #{ENV.fetch('SEED_ENV', 'demo')}"

# =============================================================================
# 1. PRODUCTS (Essential - Required by other models)
# =============================================================================
puts "\n📦 Seeding Products..."

products_data = [
  { code: 'PMS', name: 'Property Management System', description: 'Sistema de gestão hoteleira', active: true },
  { code: 'RES', name: 'Motor de Reservas', description: 'Sistema de reservas online', active: true },
  { code: 'CHN', name: 'Channel Manager', description: 'Gerenciador de canais de distribuição', active: true }
]

products = products_data.map do |data|
  Product.find_or_create_by!(code: data[:code]) do |product|
    product.name = data[:name]
    product.description = data[:description]
    product.active = data[:active]
  end
end

puts "   ✓ Created/Updated #{products.size} products"

# =============================================================================
# 2. PLANS (Essential - Required for subscriptions)
# =============================================================================
puts "\n💎 Seeding Plans..."

plans_data = [
  # PMS Plans
  {
    product_code: 'PMS',
    code: 'pms_basic',
    amount_cents: 9900,
    interval: 'monthly',
    active: true
  },
  {
    product_code: 'PMS',
    code: 'pms_pro',
    amount_cents: 29900,
    interval: 'monthly',
    active: true
  },
  {
    product_code: 'PMS',
    code: 'pms_enterprise',
    amount_cents: 99900,
    interval: 'monthly',
    active: true
  },
  # Reservas Plans
  {
    product_code: 'RES',
    code: 'res_starter',
    amount_cents: 4900,
    interval: 'monthly',
    active: true
  },
  {
    product_code: 'RES',
    code: 'res_growth',
    amount_cents: 19900,
    interval: 'monthly',
    active: true
  },
  # Channel Plans
  {
    product_code: 'CHN',
    code: 'chn_basic',
    amount_cents: 14900,
    interval: 'monthly',
    active: true
  },
  # Annual Plans (with discount)
  {
    product_code: 'PMS',
    code: 'pms_pro_annual',
    amount_cents: 299000,
    interval: 'yearly',
    active: true
  }
]

plans = plans_data.map do |data|
  product = products.find { |p| p.code == data[:product_code] }

  Plan.find_or_create_by!(
    tenant_id: 1,
    product_id: product.id,
    code: data[:code],
    version: 1
  ) do |plan|
    plan.amount_cents = data[:amount_cents]
    plan.interval = data[:interval]
    plan.active = data[:active]
    plan.metadata = { created_by: 'seed' }
  end
end

puts "   ✓ Created/Updated #{plans.size} plans"

# Stop here if minimal seed
if ENV['SEED_ENV'] == 'minimal'
  puts "\n✅ Minimal seed completed!"
  puts "   - #{products.size} products"
  puts "   - #{plans.size} plans"
  exit
end

# =============================================================================
# 3. CUSTOMERS (Demo Data)
# =============================================================================
puts "\n👥 Seeding Customers..."

customers_data = [
  {
    external_ref: 'cust_001',
    email: 'joao.silva@hotel.com',
    name: 'João Silva',
    doc_number: Faker::IdNumber.brazilian_citizen_number,
    phone: '+5511999887766',
    gateway_provider: 'pagarme'
  },
  {
    external_ref: 'cust_002',
    email: 'maria.santos@pousada.com',
    name: 'Maria Santos',
    doc_number: Faker::IdNumber.brazilian_citizen_number,
    phone: '+5521988776655',
    gateway_provider: 'pagarme'
  },
  {
    external_ref: 'cust_003',
    email: 'pedro.oliveira@resort.com',
    name: 'Pedro Oliveira',
    doc_number: Faker::IdNumber.brazilian_citizen_number,
    phone: '+5531977665544',
    gateway_provider: 'pagarme'
  },
  {
    external_ref: 'cust_004',
    email: 'ana.costa@hospedagem.com',
    name: 'Ana Costa',
    doc_number: Faker::IdNumber.brazilian_citizen_number,
    phone: '+5541966554433',
    gateway_provider: 'stripe'
  }
]

customers = customers_data.map do |data|
  Customer.find_or_create_by!(
    tenant_id: 1,
    external_ref: data[:external_ref]
  ) do |customer|
    customer.email = data[:email]
    customer.name = data[:name]
    customer.doc_number = data[:doc_number]
    customer.phone = data[:phone]
    customer.gateway_provider = data[:gateway_provider]
    customer.gateway_customer_id = "gw_#{SecureRandom.hex(8)}"
    customer.metadata = { created_by: 'seed' }
  end
end

puts "   ✓ Created/Updated #{customers.size} customers"

# =============================================================================
# 4. PAYMENT METHODS (Demo Data)
# =============================================================================
puts "\n💳 Seeding Payment Methods..."

payment_methods_data = [
  {
    customer_ref: 'cust_001',
    brand: 'visa',
    last4: '4242',
    exp_month: 12,
    exp_year: 2025,
    default: true
  },
  {
    customer_ref: 'cust_002',
    brand: 'mastercard',
    last4: '5555',
    exp_month: 6,
    exp_year: 2026,
    default: true
  },
  {
    customer_ref: 'cust_003',
    brand: 'visa',
    last4: '1234',
    exp_month: 3,
    exp_year: 2025,
    default: true
  },
  {
    customer_ref: 'cust_004',
    brand: 'amex',
    last4: '9876',
    exp_month: 9,
    exp_year: 2027,
    default: true
  }
]

payment_methods = payment_methods_data.map do |data|
  customer = customers.find { |c| c.external_ref == data[:customer_ref] }

  PaymentMethod.find_or_create_by!(
    tenant_id: 1,
    customer_id: customer.id,
    last4: data[:last4]
  ) do |pm|
    pm.gateway_provider = customer.gateway_provider
    pm.gateway_token = "pm_tok_#{SecureRandom.hex(12)}"
    pm.brand = data[:brand]
    pm.exp_month = data[:exp_month]
    pm.exp_year = data[:exp_year]
    pm.default = data[:default]
  end
end

puts "   ✓ Created/Updated #{payment_methods.size} payment methods"

# =============================================================================
# 5. SUBSCRIPTIONS (Demo Data)
# =============================================================================
puts "\n🔄 Seeding Subscriptions..."

subscriptions_data = [
  {
    customer_ref: 'cust_001',
    plan_code: 'pms_pro',
    status: 'active',
    gateway_provider: 'pagarme'
  },
  {
    customer_ref: 'cust_002',
    plan_code: 'res_growth',
    status: 'active',
    gateway_provider: 'pagarme'
  },
  {
    customer_ref: 'cust_003',
    plan_code: 'chn_basic',
    status: 'suspended',
    gateway_provider: 'pagarme'
  },
  {
    customer_ref: 'cust_004',
    plan_code: 'pms_enterprise',
    status: 'active',
    gateway_provider: 'stripe'
  }
]

subscriptions = subscriptions_data.map.with_index do |data, index|
  customer = customers.find { |c| c.external_ref == data[:customer_ref] }
  plan = plans.find { |p| p.code == data[:plan_code] }

  Subscription.find_or_create_by!(
    tenant_id: 1,
    product_id: plan.product_id,
    external_id: "sub_#{customer.external_ref}_#{plan.code}"
  ) do |subscription|
    subscription.customer_id = customer.id
    subscription.plan_id = plan.id
    subscription.gateway_provider = data[:gateway_provider]
    subscription.status = data[:status]
    subscription.gateway_subscription_id = "gw_sub_#{SecureRandom.hex(8)}"
    subscription.current_period_start = Time.current
    subscription.current_period_end = 1.month.from_now
    subscription.metadata = { created_by: 'seed' }
  end
end

puts "   ✓ Created/Updated #{subscriptions.size} subscriptions"

# =============================================================================
# 6. PAYMENTS (Demo Data)
# =============================================================================
puts "\n💰 Seeding Payments..."

payments_data = [
  {
    customer_ref: 'cust_001',
    plan_code: 'pms_pro',
    charge_type_code: 'subscription_initial',
    amount_cents: 29900,
    status: 'paid'
  },
  {
    customer_ref: 'cust_002',
    plan_code: 'res_growth',
    charge_type_code: 'subscription_recurring',
    amount_cents: 19900,
    status: 'paid'
  },
  {
    customer_ref: 'cust_003',
    plan_code: 'chn_basic',
    charge_type_code: 'subscription_recurring',
    amount_cents: 14900,
    status: 'failed'
  },
  {
    customer_ref: 'cust_001',
    plan_code: nil,
    charge_type_code: 'one_time',
    amount_cents: 5000,
    status: 'paid'
  }
]

payments = payments_data.map.with_index do |data, index|
  customer = customers.find { |c| c.external_ref == data[:customer_ref] }
  plan = data[:plan_code] ? plans.find { |p| p.code == data[:plan_code] } : nil
  charge_type = ChargeType.find_by(code: data[:charge_type_code])
  payment_method = payment_methods.find { |pm| pm.customer_id == customer.id }

  Payment.find_or_create_by!(
    tenant_id: 1,
    product_id: plan&.product_id || products.first.id,
    external_id: "pay_#{SecureRandom.hex(8)}"
  ) do |payment|
    payment.customer_id = customer.id
    payment.payment_method_id = payment_method.id
    payment.charge_type_id = charge_type&.id
    payment.gateway_provider = customer.gateway_provider
    payment.amount_cents = data[:amount_cents]
    payment.currency = 'BRL'
    payment.status = data[:status]
    payment.gateway_charge_id = "gw_charge_#{SecureRandom.hex(8)}"
    payment.gateway_response = { gateway: customer.gateway_provider, status: data[:status] }
    payment.metadata = { created_by: 'seed', plan_code: data[:plan_code] }
  end
end

puts "   ✓ Created/Updated #{payments.size} payments"

# Only seed reference data below this point in demo mode
# Status tables and charge types are foundational

# =============================================================================
# 7. PAYMENT STATUSES (Foundational)
# =============================================================================
puts "\n📊 Seeding Payment Statuses..."

payment_statuses_data = [
  { code: 'created', name: 'Created', category: 'pending', description: 'Payment intent created, awaiting processing', final_state: false },
  { code: 'processing', name: 'Processing', category: 'pending', description: 'Payment being processed by gateway', final_state: false },
  { code: 'authorized', name: 'Authorized', category: 'pending', description: 'Payment authorized, pending capture', final_state: false },
  { code: 'paid', name: 'Paid', category: 'success', description: 'Payment successfully completed', final_state: true },
  { code: 'failed', name: 'Failed', category: 'failed', description: 'Payment failed', final_state: true },
  { code: 'refunded', name: 'Refunded', category: 'reversed', description: 'Payment refunded', final_state: true },
  { code: 'canceled', name: 'Canceled', category: 'failed', description: 'Payment canceled', final_state: true }
]

payment_statuses_data.each do |data|
  PaymentStatus.find_or_create_by!(code: data[:code]) do |status|
    status.name = data[:name]
    status.category = data[:category]
    status.description = data[:description]
    status.final_state = data[:final_state]
  end
end

puts "   ✓ Created/Updated #{PaymentStatus.count} payment statuses"

# =============================================================================
# 8. SUBSCRIPTION STATUSES (Foundational)
# =============================================================================
puts "\n🔄 Seeding Subscription Statuses..."

subscription_statuses_data = [
  { code: 'pending', name: 'Pending', category: 'inactive', description: 'Subscription pending activation', billable: false },
  { code: 'active', name: 'Active', category: 'active', description: 'Subscription active and billing', billable: true },
  { code: 'past_due', name: 'Past Due', category: 'suspended', description: 'Payment failed, in dunning', billable: true },
  { code: 'canceled', name: 'Canceled', category: 'inactive', description: 'Subscription canceled', billable: false },
  { code: 'expired', name: 'Expired', category: 'inactive', description: 'Subscription expired', billable: false }
]

subscription_statuses_data.each do |data|
  SubscriptionStatus.find_or_create_by!(code: data[:code]) do |status|
    status.name = data[:name]
    status.category = data[:category]
    status.description = data[:description]
    status.billable = data[:billable]
  end
end

puts "   ✓ Created/Updated #{SubscriptionStatus.count} subscription statuses"

# =============================================================================
# 9. INVOICE STATUSES (Foundational)
# =============================================================================
puts "\n📄 Seeding Invoice Statuses..."

invoice_statuses_data = [
  { code: 'open', name: 'Open', category: 'open', description: 'Invoice open, awaiting payment', payable: true },
  { code: 'paid', name: 'Paid', category: 'closed', description: 'Invoice paid', payable: false },
  { code: 'uncollectible', name: 'Uncollectible', category: 'closed', description: 'Invoice marked as uncollectible', payable: false },
  { code: 'canceled', name: 'Canceled', category: 'canceled', description: 'Invoice canceled', payable: false },
  { code: 'void', name: 'Void', category: 'canceled', description: 'Invoice voided', payable: false }
]

invoice_statuses_data.each do |data|
  InvoiceStatus.find_or_create_by!(code: data[:code]) do |status|
    status.name = data[:name]
    status.category = data[:category]
    status.description = data[:description]
    status.payable = data[:payable]
  end
end

puts "   ✓ Created/Updated #{InvoiceStatus.count} invoice statuses"

# =============================================================================
# 10. TRANSACTION TYPES (Foundational)
# =============================================================================
puts "\n🔀 Seeding Transaction Types..."

transaction_types_data = [
  { code: 'auth', name: 'Authorization', direction: 'debit', description: 'Authorization hold on payment method' },
  { code: 'capture', name: 'Capture', direction: 'debit', description: 'Capture of previously authorized amount' },
  { code: 'refund', name: 'Refund', direction: 'credit', description: 'Refund of captured payment' },
  { code: 'void', name: 'Void', direction: 'credit', description: 'Void of authorization before capture' }
]

transaction_types_data.each do |data|
  TransactionType.find_or_create_by!(code: data[:code]) do |type|
    type.name = data[:name]
    type.direction = data[:direction]
    type.description = data[:description]
  end
end

puts "   ✓ Created/Updated #{TransactionType.count} transaction types"

# =============================================================================
# 11. CHARGE TYPES (Foundational)
# =============================================================================
puts "\n💳 Seeding Charge Types..."

charge_types_data = [
  { code: 'one_time', name: 'One-time Payment', category: 'one_time', description: 'Single one-time payment for products or services', requires_subscription: false, active: true },
  { code: 'subscription_initial', name: 'Initial Subscription Payment', category: 'recurring', description: 'First payment when creating a new subscription', requires_subscription: true, active: true },
  { code: 'subscription_recurring', name: 'Recurring Subscription Payment', category: 'recurring', description: 'Recurring payment for active subscription cycles', requires_subscription: true, active: true },
  { code: 'installment', name: 'Installment Payment', category: 'installment', description: 'Payment split into multiple installments', requires_subscription: false, active: true },
  { code: 'setup_fee', name: 'Setup Fee', category: 'one_time', description: 'One-time setup or onboarding fee', requires_subscription: false, active: true },
  { code: 'add_on', name: 'Add-on/Upsell', category: 'one_time', description: 'Additional one-time charge for add-ons or upgrades', requires_subscription: false, active: true },
  { code: 'trial_conversion', name: 'Trial Conversion Payment', category: 'recurring', description: 'First payment after trial period ends', requires_subscription: true, active: true },
  { code: 'usage_based', name: 'Usage-based Payment', category: 'one_time', description: 'Payment based on metered usage', requires_subscription: false, active: true }
]

charge_types_data.each do |data|
  ChargeType.find_or_create_by!(code: data[:code]) do |type|
    type.name = data[:name]
    type.category = data[:category]
    type.description = data[:description]
    type.requires_subscription = data[:requires_subscription]
    type.active = data[:active]
  end
end

puts "   ✓ Created/Updated #{ChargeType.count} charge types"

# =============================================================================
# 12. GATEWAY STATUS MAPPINGS (Foundational)
# =============================================================================
puts "\n🔀 Seeding Gateway Status Mappings..."

# Pagar.me mappings
pagarme_mappings = [
  { gateway: 'pagarme', entity: 'Payment', gateway_status: 'waiting_payment', canonical_status: 'created' },
  { gateway: 'pagarme', entity: 'Payment', gateway_status: 'processing', canonical_status: 'processing' },
  { gateway: 'pagarme', entity: 'Payment', gateway_status: 'authorized', canonical_status: 'authorized' },
  { gateway: 'pagarme', entity: 'Payment', gateway_status: 'paid', canonical_status: 'paid' },
  { gateway: 'pagarme', entity: 'Payment', gateway_status: 'refunded', canonical_status: 'refunded' },
  { gateway: 'pagarme', entity: 'Payment', gateway_status: 'refused', canonical_status: 'failed' },
  { gateway: 'pagarme', entity: 'Payment', gateway_status: 'canceled', canonical_status: 'canceled' },
  { gateway: 'pagarme', entity: 'Subscription', gateway_status: 'pending', canonical_status: 'pending' },
  { gateway: 'pagarme', entity: 'Subscription', gateway_status: 'active', canonical_status: 'active' },
  { gateway: 'pagarme', entity: 'Subscription', gateway_status: 'past_due', canonical_status: 'past_due' },
  { gateway: 'pagarme', entity: 'Subscription', gateway_status: 'canceled', canonical_status: 'canceled' },
  { gateway: 'pagarme', entity: 'Subscription', gateway_status: 'ended', canonical_status: 'expired' }
]

# Stripe mappings
stripe_mappings = [
  { gateway: 'stripe', entity: 'Payment', gateway_status: 'requires_payment_method', canonical_status: 'created' },
  { gateway: 'stripe', entity: 'Payment', gateway_status: 'requires_confirmation', canonical_status: 'created' },
  { gateway: 'stripe', entity: 'Payment', gateway_status: 'processing', canonical_status: 'processing' },
  { gateway: 'stripe', entity: 'Payment', gateway_status: 'requires_capture', canonical_status: 'authorized' },
  { gateway: 'stripe', entity: 'Payment', gateway_status: 'succeeded', canonical_status: 'paid' },
  { gateway: 'stripe', entity: 'Payment', gateway_status: 'canceled', canonical_status: 'canceled' },
  { gateway: 'stripe', entity: 'Subscription', gateway_status: 'incomplete', canonical_status: 'pending' },
  { gateway: 'stripe', entity: 'Subscription', gateway_status: 'active', canonical_status: 'active' },
  { gateway: 'stripe', entity: 'Subscription', gateway_status: 'past_due', canonical_status: 'past_due' },
  { gateway: 'stripe', entity: 'Subscription', gateway_status: 'canceled', canonical_status: 'canceled' },
  { gateway: 'stripe', entity: 'Subscription', gateway_status: 'unpaid', canonical_status: 'past_due' }
]

# Adyen mappings
adyen_mappings = [
  { gateway: 'adyen', entity: 'Payment', gateway_status: 'Received', canonical_status: 'created' },
  { gateway: 'adyen', entity: 'Payment', gateway_status: 'Pending', canonical_status: 'processing' },
  { gateway: 'adyen', entity: 'Payment', gateway_status: 'Authorised', canonical_status: 'authorized' },
  { gateway: 'adyen', entity: 'Payment', gateway_status: 'SentForSettle', canonical_status: 'processing' },
  { gateway: 'adyen', entity: 'Payment', gateway_status: 'Settled', canonical_status: 'paid' },
  { gateway: 'adyen', entity: 'Payment', gateway_status: 'Refused', canonical_status: 'failed' },
  { gateway: 'adyen', entity: 'Payment', gateway_status: 'Cancelled', canonical_status: 'canceled' },
  { gateway: 'adyen', entity: 'Payment', gateway_status: 'Refunded', canonical_status: 'refunded' }
]

(pagarme_mappings + stripe_mappings + adyen_mappings).each do |data|
  GatewayStatusMapping.find_or_create_by!(
    gateway_provider: data[:gateway],
    entity_type: data[:entity],
    gateway_status: data[:gateway_status]
  ) do |mapping|
    mapping.canonical_status = data[:canonical_status]
  end
end

puts "   ✓ Created/Updated #{GatewayStatusMapping.count} gateway status mappings"

# =============================================================================
# SUMMARY
# =============================================================================
puts "\n" + "="*60
puts "✅ Seed completed successfully!"
puts "="*60
puts "📊 Summary:"
puts "   - Products: #{Product.count}"
puts "   - Plans: #{Plan.count}"
puts "   - Customers: #{Customer.count}"
puts "   - Payment Methods: #{PaymentMethod.count}"
puts "   - Subscriptions: #{Subscription.count}"
puts "   - Payments: #{Payment.count}"
puts "   - Charge Types: #{ChargeType.count}"
puts "   - Payment Statuses: #{PaymentStatus.count}"
puts "   - Subscription Statuses: #{SubscriptionStatus.count}"
puts "   - Gateway Mappings: #{GatewayStatusMapping.count}"
puts "\n💡 Tip: Run 'rails console' to explore the data"
puts "="*60
