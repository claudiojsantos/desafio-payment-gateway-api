# Múltiplos Produtos na Mesma Fatura

> Explicação técnica de como o projeto lida com **consolidação de faturas** de diferentes produtos em uma única cobrança.

---

## 📋 Índice

- [Visão Geral](#visão-geral)
- [Estrutura de Dados](#estrutura-de-dados)
- [Exemplo Prático](#exemplo-prático)
- [Como Fica a Fatura](#como-fica-a-fatura-para-o-cliente)
- [Benefícios da Arquitetura](#benefícios-da-arquitetura)
- [Schema SQL](#schema-resumido)
- [Conclusão](#conclusão)

---

## Visão Geral

### Resposta Direta

O projeto implementa o padrão **"Consolidated Invoice"** (Fatura Consolidada) que permite agrupar faturas de diferentes produtos (PMS, Motor de Reservas, Channel Manager) em uma única cobrança para o cliente.

### Problema Resolvido

**Antes da consolidação:**
- Cliente recebe 3 faturas separadas (PMS, Motor, Channel)
- 3 cobranças no cartão de crédito
- Difícil rastrear total mensal

**Depois da consolidação:**
- Cliente recebe 1 fatura única
- 1 cobrança no cartão de crédito
- Total mensal claro e rastreável

---

## Estrutura de Dados

### Diagrama de Relacionamento

```
┌─────────────────────────────────────────────────────────────────┐
│                   CONSOLIDATED_INVOICE                          │
│  (Fatura Mestre - Uma cobrança para o cliente)                  │
├─────────────────────────────────────────────────────────────────┤
│ • id: UUID                                                      │
│ • customer_id: Quem vai pagar                                   │
│ • total_amount_cents: Soma de todos os itens                    │
│ • due_date: Data de vencimento única                            │
│ • status: pending / paid / failed                               │
│ • billing_period: "2025-01" (mensal)                            │
└────────────────────────┬────────────────────────────────────────┘
                         │
                         │ has_many (1:N)
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│              CONSOLIDATED_INVOICE_ITEMS                         │
│  (Linhas da fatura - Lista de itens)                            │
├─────────────────────────────────────────────────────────────────┤
│ • consolidated_invoice_id: Fatura mestre                        │
│ • invoice_id: Fatura específica de um produto                   │
└────────────────────────┬────────────────────────────────────────┘
                         │
                         │ belongs_to (N:1)
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│                        INVOICES                                 │
│  (Fatura individual por produto/assinatura)                     │
├─────────────────────────────────────────────────────────────────┤
│ • id: UUID                                                      │
│ • product_id: PMS / RES / CHN                                   │
│ • subscription_id: Assinatura específica                        │
│ • amount_cents: Valor deste produto                             │
│ • consolidated_invoice_id: Opcional (NULL se avulso)            │
└─────────────────────────────────────────────────────────────────┘
```

### Models Principais

#### 1. ConsolidatedInvoice (Fatura Consolidada)

**Localização:** `app/models/consolidated_invoice.rb`

**Responsabilidades:**
- Agrupa múltiplas faturas (invoices)
- Mantém valor total consolidado
- Gerencia status de pagamento unificado
- Vínculo com customer (quem paga)

#### 2. ConsolidatedInvoiceItem (Item de Linha)

**Localização:** `app/models/consolidated_invoice_item.rb`

**Responsabilidades:**
- Join table entre ConsolidatedInvoice e Invoice
- Garante que cada invoice só está em uma consolidada (uniqueness)
- Permite listar todos os produtos de uma fatura consolidada

#### 3. Invoice (Fatura Individual)

**Localização:** `app/models/invoice.rb`

**Responsabilidades:**
- Representa cobrança de um produto específico
- Pode existir sozinha (avulsa) ou dentro de uma consolidada
- Mantém vínculo com subscription e product

---

## Exemplo Prático

### Cenário: Hotel XYZ usa 3 produtos

**Passo 1: Criar assinaturas dos produtos**

```ruby
# 1.1 Assinatura do PMS (R$ 299,00/mês)
pms_subscription = Subscription.create!(
  customer: hotel_xyz,
  product: Product.find_by(code: 'PMS'),
  plan: Plan.find_by(code: 'basic_pms'),
  amount_cents: 29900,
  current_period_start: Date.new(2025, 1, 1),
  current_period_end: Date.new(2025, 1, 31)
)

# 1.2 Assinatura do Motor de Reservas (R$ 199,00/mês)
motor_subscription = Subscription.create!(
  customer: hotel_xyz,
  product: Product.find_by(code: 'RES'),
  plan: Plan.find_by(code: 'basic_motor'),
  amount_cents: 19900,
  current_period_start: Date.new(2025, 1, 1),
  current_period_end: Date.new(2025, 1, 31)
)

# 1.3 Assinatura do Channel Manager (R$ 149,00/mês)
channel_subscription = Subscription.create!(
  customer: hotel_xyz,
  product: Product.find_by(code: 'CHN'),
  plan: Plan.find_by(code: 'basic_channel'),
  amount_cents: 14900,
  current_period_start: Date.new(2025, 1, 1),
  current_period_end: Date.new(2025, 1, 31)
)
```

**Passo 2: No fim do mês, gerar faturas individuais**

```ruby
# 2.1 Fatura do PMS
invoice_pms = Invoice.create!(
  customer: hotel_xyz,
  subscription: pms_subscription,
  product: Product.find_by(code: 'PMS'),
  amount_cents: 29900,
  due_date: Date.new(2025, 2, 1),
  billing_period: '2025-01',
  status: 'pending'
)

# 2.2 Fatura do Motor
invoice_motor = Invoice.create!(
  customer: hotel_xyz,
  subscription: motor_subscription,
  product: Product.find_by(code: 'RES'),
  amount_cents: 19900,
  due_date: Date.new(2025, 2, 1),
  billing_period: '2025-01',
  status: 'pending'
)

# 2.3 Fatura do Channel
invoice_channel = Invoice.create!(
  customer: hotel_xyz,
  subscription: channel_subscription,
  product: Product.find_by(code: 'CHN'),
  amount_cents: 14900,
  due_date: Date.new(2025, 2, 1),
  billing_period: '2025-01',
  status: 'pending'
)
```

**Passo 3: Criar fatura consolidada (UMA cobrança única)**

```ruby
# 3.1 Criar fatura mestre
consolidated = ConsolidatedInvoice.create!(
  customer: hotel_xyz,
  total_amount_cents: 64700,  # R$ 647,00 (299 + 199 + 149)
  due_date: Date.new(2025, 2, 1),
  billing_period: '2025-01',
  status: 'pending',
  external_id: "INV-2025-01-#{hotel_xyz.id}"
)

# 3.2 Adicionar os 3 itens (linhas) na fatura
ConsolidatedInvoiceItem.create!(
  consolidated_invoice: consolidated,
  invoice: invoice_pms
)

ConsolidatedInvoiceItem.create!(
  consolidated_invoice: consolidated,
  invoice: invoice_motor
)

ConsolidatedInvoiceItem.create!(
  consolidated_invoice: consolidated,
  invoice: invoice_channel
)

# 3.3 Atualizar invoices para apontar para a consolidada
invoice_pms.update!(consolidated_invoice: consolidated)
invoice_motor.update!(consolidated_invoice: consolidated)
invoice_channel.update!(consolidated_invoice: consolidated)
```

**Passo 4: Cobrar cliente (uma única transação)**

```ruby
# 4. Criar cobrança única no gateway
payment = Payment.create!(
  customer: hotel_xyz,
  amount_cents: consolidated.total_amount_cents,  # R$ 647,00
  payment_method: hotel_xyz.default_payment_method,
  gateway_provider: 'pagarme',
  metadata: {
    consolidated_invoice_id: consolidated.id,
    invoice_ids: consolidated.invoice_ids,
    description: "Fatura consolidada Janeiro/2025"
  }
)

# Cliente vê UMA cobrança de R$ 647,00 no cartão
```

---

## Como Fica a Fatura para o Cliente

### Visualização da Fatura Consolidada

```
╔═══════════════════════════════════════════════════════════════╗
║               FATURA CONSOLIDADA - JANEIRO/2025               ║
╠═══════════════════════════════════════════════════════════════╣
║ Cliente: Hotel XYZ                                            ║
║ CNPJ: 12.345.678/0001-90                                      ║
║ Vencimento: 01/02/2025                                        ║
║ Nº Fatura: INV-2025-01-123                                    ║
╠═══════════════════════════════════════════════════════════════╣
║                          SERVIÇOS                             ║
╠═══════════════════════════════════════════════════════════════╣
║ 1. PMS Básico (Plano Mensal)                  R$ 299,00       ║
║    └─ Período: 01/01/2025 - 31/01/2025                        ║
║    └─ ID: #INV-PMS-001                                        ║
║                                                               ║
║ 2. Motor de Reservas (Plano Mensal)           R$ 199,00       ║
║    └─ Período: 01/01/2025 - 31/01/2025                        ║
║    └─ ID: #INV-RES-002                                        ║
║                                                               ║
║ 3. Channel Manager (Plano Mensal)             R$ 149,00       ║
║    └─ Período: 01/01/2025 - 31/01/2025                        ║
║    └─ ID: #INV-CHN-003                                        ║
╠═══════════════════════════════════════════════════════════════╣
║ SUBTOTAL                                       R$ 647,00      ║
║ TAXAS                                          R$   0,00      ║
╠═══════════════════════════════════════════════════════════════╣
║ TOTAL                                          R$ 647,00      ║
╚═══════════════════════════════════════════════════════════════╝

Método de Pagamento: **** **** **** 1234 (Visa)
Status: Pendente
```

---

## Benefícios da Arquitetura

### 1. Flexibilidade ✅

**Cliente pode escolher:**
- Pagar tudo junto (fatura consolidada)
- Pagar produtos separadamente (faturas avulsas)

```ruby
# Visualizar total consolidado
consolidated.total_amount_cents  # => 64700 (R$ 647,00)

# Ou ver detalhes por produto
consolidated.invoices.each do |invoice|
  puts "#{invoice.product.name}: R$ #{invoice.amount_cents / 100.0}"
end
# => PMS Básico: R$ 299.0
# => Motor de Reservas: R$ 199.0
# => Channel Manager: R$ 149.0
```

### 2. Rastreabilidade ✅

**Saber exatamente o que foi cobrado:**

```ruby
# Quais produtos estão na fatura?
consolidated.invoices.map { |inv| inv.product.code }
# => ["PMS", "RES", "CHN"]

# Ver assinatura de cada produto
consolidated.invoices.map { |inv| [inv.product.code, inv.subscription_id] }
# => [["PMS", 1], ["RES", 2], ["CHN", 3]]

# Status individual de cada invoice
consolidated.invoices.map { |inv| [inv.product.code, inv.status] }
# => [["PMS", "pending"], ["RES", "pending"], ["CHN", "pending"]]
```

### 3. Controle Financeiro ✅

**Relatórios detalhados:**

```ruby
# Total por produto no mês
Invoice.where(
  customer: hotel_xyz,
  billing_period: '2025-01'
).group(:product_id).sum(:amount_cents)
# => {1 => 29900, 2 => 19900, 3 => 14900}

# Faturas consolidadas pagas no mês
ConsolidatedInvoice.where(
  customer: hotel_xyz,
  status: 'paid',
  billing_period: '2025-01'
).sum(:total_amount_cents)
# => 64700

# MRR (Monthly Recurring Revenue) por produto
Product.all.map do |product|
  mrr = Invoice.where(product: product, status: 'paid')
               .where('created_at >= ?', 1.month.ago)
               .sum(:amount_cents)
  [product.name, mrr / 100.0]
end
```

### 4. Cobrança Unificada ✅

**Uma transação no gateway:**

```ruby
# UMA cobrança no Pagar.me
Payment.create!(
  customer: hotel_xyz,
  amount_cents: consolidated.total_amount_cents,  # R$ 647,00
  metadata: {
    consolidated_invoice_id: consolidated.id,
    invoice_ids: consolidated.invoice_ids,
    breakdown: {
      pms: 29900,
      motor: 19900,
      channel: 14900
    }
  }
)

# Cliente vê no extrato:
# "HOSPEDIN - Fatura Janeiro/2025 - R$ 647,00"
```

### 5. Gestão de Status ✅

**Status sincronizado:**

```ruby
# Quando pagamento é confirmado
payment.update!(status: 'paid')

# Atualizar fatura consolidada
consolidated.update!(status: 'paid')

# Atualizar todas as invoices individuais
consolidated.invoices.update_all(status: 'paid')

# Resultado: tudo sincronizado
consolidated.paid?      # => true
invoice_pms.paid?       # => true
invoice_motor.paid?     # => true
invoice_channel.paid?   # => true
```

---

## Casos de Uso

### Caso 1: Cliente com Todos os Produtos

**Resultado:** Fatura consolidada com 3 itens (PMS + Motor + Channel)

```ruby
# Gerar fatura consolidada mensal
ConsolidationService.new.call(
  customer: customer,
  billing_period: '2025-01'
)
# => ConsolidatedInvoice (total: R$ 647,00, 3 invoices)
```

### Caso 2: Cliente com Apenas 1 Produto

**Resultado:** Invoice avulsa (não consolidada)

```ruby
# Invoice sem consolidação
invoice = Invoice.create!(
  customer: customer,
  subscription: pms_subscription,
  product: pms_product,
  amount_cents: 29900,
  consolidated_invoice_id: nil  # Avulsa
)

invoice.consolidated?  # => false
```

### Caso 3: Cliente Cancela um Produto no Meio do Mês

**Resultado:** Fatura proporcional (pro-rata)

```ruby
# Calcular dias usados
days_used = (cancellation_date - period_start).to_i
days_in_month = (period_end - period_start).to_i
prorated_amount = (subscription.amount_cents * days_used / days_in_month).to_i

# Criar invoice proporcional
Invoice.create!(
  customer: customer,
  subscription: subscription,
  amount_cents: prorated_amount,
  metadata: {
    prorated: true,
    days_used: days_used,
    original_amount: subscription.amount_cents
  }
)
```

### Caso 4: Add-on (Cobrança Extra)

**Resultado:** Invoice adicional na mesma consolidada

```ruby
# Cobrança de add-on (ex: SMS extra)
addon_invoice = Invoice.create!(
  customer: customer,
  subscription: nil,  # Não é recorrente
  product: sms_product,
  amount_cents: 5000,  # R$ 50,00
  billing_period: '2025-01'
)

# Adicionar na fatura consolidada existente
consolidated.invoices << addon_invoice
consolidated.update!(
  total_amount_cents: consolidated.invoices.sum(:amount_cents)
)

# Nova fatura: R$ 697,00 (647 + 50 add-on)
```

---

## Fluxo Completo

### Diagrama de Sequência - Geração de Fatura Consolidada

```mermaid
sequenceDiagram
    participant Cron as Sidekiq Cron
    participant Job as BillingJob
    participant Service as ConsolidationService
    participant DB as Database
    participant Gateway as Pagar.me

    Cron->>Job: Trigger (dia 1 do mês)
    Job->>Service: call(customer, period)

    Service->>DB: Find active subscriptions
    DB-->>Service: [PMS, Motor, Channel]

    loop For each subscription
        Service->>DB: Create Invoice
    end

    Service->>DB: Create ConsolidatedInvoice
    Service->>DB: Create ConsolidatedInvoiceItems
    Service->>DB: Link invoices to consolidated

    Service->>Gateway: Create Charge (total)
    Gateway-->>Service: Charge created

    Service-->>Job: ConsolidatedInvoice
    Job->>Customer: Send email with invoice
```

---

## Conclusão

### O projeto lida com múltiplos produtos na mesma fatura através de:

1. ✅ **ConsolidatedInvoice** - Fatura mestre com total único
2. ✅ **ConsolidatedInvoiceItem** - Linhas de itens (join table)
3. ✅ **Invoice** - Faturas individuais por produto/assinatura
4. ✅ **Polymorphic `billable_context`** - Permite vincular a diferentes contextos (Subscription, Reservation, Add-on)
5. ✅ **Campo `product_id`** - Diferencia qual produto gerou cada invoice
6. ✅ **Multi-tenancy** - Isolamento por `tenant_id`
7. ✅ **Metadata JSONB** - Flexibilidade para dados adicionais

### Resultado

**Cliente vê:**
- ✅ Uma única fatura de **R$ 647,00**
- ✅ Um extrato detalhado dos 3 produtos
- ✅ Uma cobrança no cartão de crédito

**Sistema mantém:**
- ✅ Rastreamento individual por produto
- ✅ Controle de status por invoice
- ✅ Relatórios financeiros detalhados
- ✅ Flexibilidade para add-ons e pro-rata

---

## Referências

- **Models**: `app/models/consolidated_invoice.rb`, `app/models/consolidated_invoice_item.rb`, `app/models/invoice.rb`
- **Migrations**: `db/migrate/*consolidated*.rb`
- **Schema**: `db/schema.rb`

---

**Documento criado em:** 2025-01-30
**Versão:** 1.0
**Última atualização:** 2025-01-30
