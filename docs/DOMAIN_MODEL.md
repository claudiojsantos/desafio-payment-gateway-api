# Domain Model - Modelagem de Domínios

> Documentação completa da modelagem de domínios (Domain-Driven Design) do Payment Gateway API, incluindo agregados, entidades, value objects e relacionamentos.

---

## 📋 Índice

1. [Visão Geral](#visão-geral)
2. [Bounded Contexts](#bounded-contexts)
3. [Agregados Principais](#agregados-principais)
4. [Diagrama de Relacionamentos](#diagrama-de-relacionamentos)
5. [Entidades Detalhadas](#entidades-detalhadas)
6. [Value Objects](#value-objects)
7. [Status e Transições de Estado](#status-e-transições-de-estado)
8. [Regras de Negócio](#regras-de-negócio)
9. [Invariantes](#invariantes)

---

## 🎯 Visão Geral

O domain model segue princípios de **Domain-Driven Design (DDD)** com foco em:

- **Ubiquitous Language** - Linguagem compartilhada entre negócio e código
- **Bounded Contexts** - Contextos bem delimitados
- **Aggregates** - Consistência transacional
- **Entities** - Identidade única e ciclo de vida
- **Value Objects** - Objetos imutáveis sem identidade própria

### Bounded Contexts Identificados

```
┌─────────────────────────────────────────────────────────────┐
│                    BILLING CONTEXT                          │
│  (Contexto Principal - Pagamentos e Cobranças)             │
│                                                             │
│  Aggregates:                                                │
│  - Payment (Charge)                                         │
│  - Subscription                                             │
│  - Customer                                                 │
│  - Invoice                                                  │
│                                                             │
│  Value Objects:                                             │
│  - Money                                                    │
│  - PaymentStatus                                            │
│  - BillingPeriod                                            │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                   CATALOG CONTEXT                           │
│  (Contexto de Catálogo - Planos e Produtos)                │
│                                                             │
│  Aggregates:                                                │
│  - Plan                                                     │
│  - Product                                                  │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                  GATEWAY CONTEXT                            │
│  (Contexto de Gateway - Integração Externa)                │
│                                                             │
│  Aggregates:                                                │
│  - GatewayStatusMapping                                     │
│  - WebhookEvent                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 🏛️ Bounded Contexts

### **1. Billing Context** (Principal)

**Responsabilidade**: Gerenciar todo ciclo de vida de cobranças, desde clientes até pagamentos e assinaturas.

**Agregados**:
- `Customer` - Cliente que realiza pagamentos
- `PaymentMethod` - Meio de pagamento tokenizado
- `Payment` - Transação de pagamento (avulso)
- `Subscription` - Assinatura recorrente
- `Invoice` - Fatura gerada por ciclo de cobrança

**Linguagem Ubíqua**:
- **Charge** = Pagamento avulso (one-time)
- **Subscription** = Assinatura recorrente
- **Billing Cycle** = Ciclo de cobrança (mensal, anual, etc.)
- **Capture** = Capturar um pagamento pré-autorizado
- **Refund** = Estornar um pagamento capturado

### **2. Catalog Context**

**Responsabilidade**: Catálogo de produtos e planos de assinatura.

**Agregados**:
- `Product` - Produto do sistema (PMS, RES, CHN)
- `Plan` - Plano de assinatura com preço e intervalo

### **3. Gateway Context**

**Responsabilidade**: Abstração de múltiplos gateways de pagamento.

**Agregados**:
- `GatewayStatusMapping` - Mapeamento de status entre gateways
- `WebhookEvent` - Evento recebido de gateway

---

## 🔷 Agregados Principais

### **Hierarquia de Agregados**

```
Customer (Aggregate Root)
├── PaymentMethod (Entity)
└── Payment (Entity)
    └── Transaction (Entity)

Subscription (Aggregate Root)
├── Invoice (Entity)
│   └── ConsolidatedInvoice (Entity)
└── DunningAttempt (Entity)

Plan (Aggregate Root)
└── ChargeType (Value Object)

Product (Aggregate Root)
```

---

## 📊 Diagrama de Relacionamentos

### **Diagrama ER Completo**

```mermaid
erDiagram
    CUSTOMER ||--o{ PAYMENT_METHOD : has
    CUSTOMER ||--o{ PAYMENT : makes
    CUSTOMER ||--o{ SUBSCRIPTION : subscribes

    PAYMENT_METHOD ||--o{ PAYMENT : used_in
    PAYMENT_METHOD ||--o{ SUBSCRIPTION : used_in

    PLAN ||--o{ SUBSCRIPTION : defines
    PRODUCT ||--o{ PAYMENT : belongs_to
    PRODUCT ||--o{ SUBSCRIPTION : belongs_to
    PRODUCT ||--o{ PLAN : offers

    SUBSCRIPTION ||--o{ INVOICE : generates
    INVOICE ||--o{ CONSOLIDATED_INVOICE_ITEM : grouped_in
    CONSOLIDATED_INVOICE ||--o{ CONSOLIDATED_INVOICE_ITEM : contains

    PAYMENT ||--o{ TRANSACTION : tracks
    SUBSCRIPTION ||--o{ DUNNING_ATTEMPT : retries

    PAYMENT_STATUS ||--o{ PAYMENT : defines_status
    SUBSCRIPTION_STATUS ||--o{ SUBSCRIPTION : defines_status
    INVOICE_STATUS ||--o{ INVOICE : defines_status
    CHARGE_TYPE ||--o{ PAYMENT : categorizes

    GATEWAY_STATUS_MAPPING ||--o{ PAYMENT : maps_status
    WEBHOOK_EVENT ||--o{ PAYMENT : notifies
```

### **Diagrama de Contextos**

```
┌─────────────────────────────────────────────────────────────┐
│                    EXTERNAL SYSTEMS                         │
│         (PMS, Motor de Reservas, Channel)                   │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│                   BILLING CONTEXT                           │
│                                                             │
│   ┌──────────┐     ┌──────────┐     ┌──────────┐          │
│   │ Customer │────▶│ Payment  │────▶│Transaction│          │
│   └──────────┘     └──────────┘     └──────────┘          │
│        │                  │                                 │
│        │                  │                                 │
│        ▼                  ▼                                 │
│   ┌──────────┐     ┌──────────┐                            │
│   │PayMethod │     │ Invoice  │                            │
│   └──────────┘     └──────────┘                            │
│        │                  ▲                                 │
│        │                  │                                 │
│        ▼                  │                                 │
│   ┌─────────────────────┐                                  │
│   │   Subscription      │──────────────────┘               │
│   └─────────────────────┘                                  │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│                  CATALOG CONTEXT                            │
│   ┌──────────┐     ┌──────────┐                            │
│   │ Product  │────▶│   Plan   │                            │
│   └──────────┘     └──────────┘                            │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│                  GATEWAY CONTEXT                            │
│   ┌──────────────────┐     ┌──────────────────┐            │
│   │ StatusMapping    │     │  WebhookEvent    │            │
│   └──────────────────┘     └──────────────────┘            │
└─────────────────────────────────────────────────────────────┘
```

---

## 📦 Entidades Detalhadas

### **1. Customer (Aggregate Root)**

**Descrição**: Representa um cliente que realiza pagamentos no sistema.

**Atributos**:
- `id` (UUID) - Identificador único
- `tenant_id` (Integer) - ID do tenant (multi-tenancy)
- `external_ref` (String) - Referência externa (ID do produto)
- `gateway_provider` (Enum) - Gateway usado (pagarme, stripe, adyen, mercadopago)
- `gateway_customer_id` (String) - ID do cliente no gateway
- `email` (String) - Email único por tenant
- `name` (String) - Nome completo
- `doc_number` (String) - CPF/CNPJ
- `phone` (String) - Telefone
- `metadata` (JSONB) - Metadados flexíveis

**Relacionamentos**:
- `has_many :payment_methods`
- `has_many :payments`
- `has_many :subscriptions`

**Invariantes**:
- Email único por tenant
- CPF/CNPJ válido (validação brasileira)
- Pertence a exatamente um tenant

**Exemplo**:
```ruby
customer = Customer.new(
  tenant_id: 1,
  external_ref: "cust_pms_001",
  email: "john@example.com",
  name: "John Doe",
  doc_number: "12345678909",
  gateway_provider: "pagarme"
)
```

---

### **2. PaymentMethod (Entity)**

**Descrição**: Método de pagamento tokenizado (cartão de crédito).

**Atributos**:
- `id` (UUID) - Identificador único
- `tenant_id` (Integer) - ID do tenant
- `customer_id` (Integer) - FK para Customer
- `gateway_provider` (Enum) - Gateway usado
- `gateway_token` (String) - Token do cartão no gateway
- `brand` (Enum) - Bandeira (visa, mastercard, amex, elo)
- `last4` (String) - Últimos 4 dígitos
- `exp_month` (Integer) - Mês de expiração (1-12)
- `exp_year` (Integer) - Ano de expiração (YYYY)
- `default` (Boolean) - Método padrão do cliente
- `deleted_at` (Timestamp) - Soft delete

**Relacionamentos**:
- `belongs_to :customer`
- `has_many :payments`
- `has_many :subscriptions`

**Invariantes**:
- Apenas um método pode ser `default` por cliente
- NUNCA armazenar PAN completo (apenas token)
- Mês entre 1-12, ano >= ano atual

**Segurança**:
- ❌ NUNCA expor `gateway_token` em serializers
- ✅ Sempre usar soft delete
- ✅ PCI-DSS SAQ-A compliant (token only)

---

### **3. Payment (Aggregate Root)**

**Descrição**: Transação de pagamento avulso (one-time charge).

**Atributos**:
- `id` (UUID) - Identificador único
- `tenant_id` (Integer) - ID do tenant
- `product_id` (Integer) - FK para Product
- `external_id` (String) - Referência externa (order_id, booking_id)
- `customer_id` (Integer) - FK para Customer
- `payment_method_id` (Integer) - FK para PaymentMethod
- `charge_type_id` (Integer) - FK para ChargeType
- `gateway_provider` (Enum) - Gateway usado
- `gateway_charge_id` (String) - ID no gateway
- `amount_cents` (Integer) - Valor em centavos
- `currency` (Enum) - Moeda (BRL, USD, EUR)
- `status` (Enum) - Status atual (ver máquina de estados)
- `gateway_response` (JSONB) - Resposta raw do gateway
- `metadata` (JSONB) - Metadados customizados

**Relacionamentos**:
- `belongs_to :customer`
- `belongs_to :payment_method`
- `belongs_to :product`
- `belongs_to :charge_type`
- `has_many :transactions`

**Máquina de Estados**:
```
created → processing → authorized → captured (paid)
   ↓                        ↓           ↓
failed                  failed      refunded
   ↓                        ↓           ↓
canceled                canceled    canceled
```

**Validações**:
- `amount_cents >= 100` (mínimo R$ 1,00)
- `currency in ['BRL', 'USD', 'EUR']`
- `external_id` único por (tenant_id, product_id)

**Exemplo**:
```ruby
payment = Payment.create!(
  tenant_id: 1,
  product_id: 1,
  external_id: "order_12345",
  customer: customer,
  payment_method: payment_method,
  amount_cents: 10000, # R$ 100,00
  currency: "BRL",
  status: "created",
  gateway_provider: "pagarme"
)
```

---

### **4. Subscription (Aggregate Root)**

**Descrição**: Assinatura recorrente com cobrança periódica.

**Atributos**:
- `id` (UUID) - Identificador único
- `tenant_id` (Integer) - ID do tenant
- `product_id` (Integer) - FK para Product
- `external_id` (String) - Referência externa
- `customer_id` (Integer) - FK para Customer
- `plan_id` (Integer) - FK para Plan
- `payment_method_id` (Integer) - FK para PaymentMethod
- `gateway_provider` (Enum) - Gateway usado
- `gateway_subscription_id` (String) - ID no gateway
- `status` (Enum) - Status atual (ver máquina de estados)
- `current_period_start` (Date) - Início do período atual
- `current_period_end` (Date) - Fim do período atual
- `metadata` (JSONB) - Metadados customizados

**Relacionamentos**:
- `belongs_to :customer`
- `belongs_to :plan`
- `belongs_to :payment_method`
- `belongs_to :product`
- `has_many :invoices`
- `has_many :dunning_attempts`

**Máquina de Estados**:
```
pending → active → past_due → canceled
             ↓          ↓          ↓
          expired   canceled   expired
```

**Regras de Negócio**:
- Cobrança automática no início de cada período
- Dunning automático em caso de falha (T+0, T+2, T+7)
- Cancelamento mantém acesso até fim do período pago
- Reativação possível apenas em status `canceled` (não `expired`)

**Exemplo**:
```ruby
subscription = Subscription.create!(
  tenant_id: 1,
  product_id: 1,
  external_id: "sub_premium_001",
  customer: customer,
  plan: premium_plan,
  payment_method: payment_method,
  status: "pending",
  current_period_start: Date.today,
  current_period_end: Date.today + 1.month,
  gateway_provider: "pagarme"
)
```

---

### **5. Invoice (Entity)**

**Descrição**: Fatura gerada por ciclo de cobrança de assinatura.

**Atributos**:
- `id` (UUID) - Identificador único
- `tenant_id` (Integer) - ID do tenant
- `product_id` (Integer) - FK para Product
- `subscription_id` (Integer) - FK para Subscription
- `consolidated_invoice_id` (Integer) - FK para ConsolidatedInvoice (opcional)
- `gateway_invoice_id` (String) - ID no gateway
- `due_date` (Date) - Data de vencimento
- `amount_cents` (Integer) - Valor em centavos
- `status` (Enum) - Status atual

**Relacionamentos**:
- `belongs_to :subscription`
- `belongs_to :product`
- `belongs_to :consolidated_invoice, optional: true`

**Máquina de Estados**:
```
draft → pending → paid
           ↓        ↓
       overdue  canceled
           ↓
       canceled
```

**Regras de Negócio**:
- Gerada automaticamente no início do ciclo
- Primeira tentativa de pagamento imediata
- Retentativas via dunning (T+2, T+7)
- Após expirar tentativas: subscription → canceled

---

### **6. Plan (Aggregate Root)**

**Descrição**: Plano de assinatura com preço e intervalo de cobrança.

**Atributos**:
- `id` (UUID) - Identificador único
- `tenant_id` (Integer) - ID do tenant
- `product_id` (Integer) - FK para Product
- `name` (String) - Nome do plano (Basic, Premium, Enterprise)
- `code` (String) - Código único (plan_basic, plan_premium)
- `amount_cents` (Integer) - Valor em centavos
- `interval` (Enum) - Intervalo (monthly, yearly, quarterly)
- `metadata` (JSONB) - Metadados (features, limits)
- `active` (Boolean) - Plano ativo para novas assinaturas

**Relacionamentos**:
- `belongs_to :product`
- `has_many :subscriptions`

**Validações**:
- `code` único por tenant
- `amount_cents >= 0` (pode ser grátis)
- `interval in ['monthly', 'yearly', 'quarterly']`

**Exemplo**:
```ruby
plan = Plan.create!(
  tenant_id: 1,
  product_id: 1,
  name: "Premium",
  code: "plan_premium",
  amount_cents: 9900, # R$ 99,00
  interval: "monthly",
  active: true,
  metadata: {
    features: ["unlimited_users", "advanced_reports"],
    max_properties: 50
  }
)
```

---

### **7. Product (Aggregate Root)**

**Descrição**: Produto do sistema que usa a billing API.

**Atributos**:
- `id` (UUID) - Identificador único
- `code` (String) - Código único (PMS, RES, CHN)
- `name` (String) - Nome descritivo
- `active` (Boolean) - Produto ativo

**Relacionamentos**:
- `has_many :plans`
- `has_many :payments`
- `has_many :subscriptions`

**Produtos Implementados**:
- `PMS` - Property Management System
- `RES` - Motor de Reservas
- `CHN` - Channel Manager

---

### **8. Transaction (Entity)**

**Descrição**: Movimentação financeira relacionada a um pagamento.

**Atributos**:
- `id` (UUID) - Identificador único
- `tenant_id` (Integer) - ID do tenant
- `product_id` (Integer) - FK para Product
- `payment_id` (Integer) - FK para Payment
- `kind` (Enum) - Tipo (auth, capture, refund, void)
- `status` (Enum) - Status (pending, approved, declined, error)
- `gateway_transaction_id` (String) - ID no gateway
- `raw` (JSONB) - Resposta raw do gateway

**Relacionamentos**:
- `belongs_to :payment`
- `belongs_to :product`

**Tipos de Transação**:
- `auth` - Autorização (reserva de valor)
- `capture` - Captura (efetivação do pagamento)
- `refund` - Estorno total ou parcial
- `void` - Cancelamento de autorização

---

## 💎 Value Objects

### **1. Money**

**Descrição**: Representa valores monetários com moeda.

**Atributos**:
- `amount_cents` (Integer) - Valor em centavos
- `currency` (String) - Código ISO 4217 (BRL, USD, EUR)

**Operações**:
- `to_decimal` - Converte para BigDecimal
- `format` - Formata para display (R$ 100,00)
- `zero?` - Verifica se é zero
- `positive?` - Verifica se é positivo

**Regras**:
- Imutável (value object)
- Armazenamento sempre em centavos (evita float)
- Comparação por valor, não identidade

**Exemplo**:
```ruby
# Armazenamento
amount_cents: 10000  # R$ 100,00

# Display
Money.new(10000, 'BRL').format
# => "R$ 100,00"
```

---

### **2. BillingPeriod**

**Descrição**: Período de cobrança de uma assinatura.

**Atributos**:
- `start_date` (Date) - Início do período
- `end_date` (Date) - Fim do período
- `interval` (String) - Intervalo (monthly, yearly)

**Operações**:
- `days_remaining` - Dias restantes no período
- `next_period` - Calcula próximo período
- `includes?(date)` - Verifica se data está no período

**Exemplo**:
```ruby
period = BillingPeriod.new(
  start_date: Date.new(2025, 10, 1),
  end_date: Date.new(2025, 10, 31),
  interval: 'monthly'
)

period.days_remaining
# => 15

period.next_period
# => BillingPeriod(2025-11-01..2025-11-30)
```

---

## 🔄 Status e Transições de Estado

### **1. Payment Status**

**Estados Disponíveis**:

| Status | Categoria | Descrição | Estado Final? |
|--------|-----------|-----------|---------------|
| `created` | pending | Pagamento criado, aguardando processamento | Não |
| `processing` | pending | Em processamento no gateway | Não |
| `authorized` | success | Autorizado (valor reservado) | Não |
| `paid` | success | Pago e capturado | Sim |
| `failed` | failed | Falha no processamento | Sim |
| `refunded` | reversed | Estornado total ou parcialmente | Sim |
| `canceled` | reversed | Cancelado antes da captura | Sim |

**Transições Válidas**:

```ruby
# Fluxo de sucesso (com captura imediata)
created → processing → paid

# Fluxo de sucesso (two-step: authorize + capture)
created → processing → authorized → paid

# Fluxo de falha
created → processing → failed

# Cancelamento
created → canceled
authorized → canceled

# Estorno (após captura)
paid → refunded
```

**Regras**:
- Estados `paid`, `failed`, `refunded`, `canceled` são finais
- Não há transição de volta após estado final
- `authorized` pode ser cancelado (void) ou capturado

---

### **2. Subscription Status**

**Estados Disponíveis**:

| Status | Categoria | Descrição | Billable? |
|--------|-----------|-----------|-----------|
| `pending` | pending | Aguardando ativação | Não |
| `active` | active | Ativa e em dia | Sim |
| `past_due` | suspended | Pagamento vencido | Não |
| `canceled` | inactive | Cancelada pelo usuário | Não |
| `expired` | inactive | Expirada (não renovada) | Não |

**Transições Válidas**:

```ruby
# Fluxo de ativação
pending → active

# Cobrança falhada
active → past_due

# Recuperação após falha
past_due → active (após pagamento bem-sucedido)

# Cancelamento
active → canceled
past_due → canceled

# Expiração natural
active → expired (fim do período sem renovação)
past_due → expired (após exaurir retentativas)
```

**Dunning Process**:
```
active → [cobrança falha] → past_due
         ↓
         Retry T+0 (imediato)
         ↓
         Retry T+2 (2 dias depois)
         ↓
         Retry T+7 (7 dias depois)
         ↓
         [se todas falharem] → canceled
```

---

### **3. Invoice Status**

**Estados Disponíveis**:

| Status | Categoria | Descrição | Payable? |
|--------|-----------|-----------|----------|
| `draft` | open | Rascunho, não enviada | Não |
| `pending` | open | Aguardando pagamento | Sim |
| `paid` | closed | Paga com sucesso | Não |
| `canceled` | canceled | Cancelada | Não |
| `overdue` | open | Vencida | Sim |

**Transições Válidas**:

```ruby
# Fluxo normal
draft → pending → paid

# Vencimento
pending → overdue

# Pagamento após vencimento
overdue → paid

# Cancelamento
pending → canceled
overdue → canceled
```

---

## 📐 Regras de Negócio

### **1. Pagamentos (Charges)**

#### **RN-001: Valor Mínimo**
- **Regra**: Todo pagamento deve ter valor mínimo de R$ 1,00 (100 centavos)
- **Justificativa**: Evitar custos de processamento maior que o valor
- **Implementação**: `validates :amount_cents, money: { minimum: 100 }`

#### **RN-002: Idempotência**
- **Regra**: Requests duplicadas com mesmo `Idempotency-Key` retornam resultado cacheado
- **Justificativa**: Evitar cobranças duplicadas em retry de rede
- **TTL**: 24 horas
- **Implementação**: Redis cache com SHA256 do body

#### **RN-003: Multi-tenancy**
- **Regra**: Todos os recursos são isolados por `tenant_id`
- **Justificativa**: Segurança e isolamento de dados
- **Implementação**: `scope :for_tenant, ->(id) { where(tenant_id: id) }`

#### **RN-004: Captura Two-Step**
- **Regra**: Pagamentos podem ser autorizados (`capture: false`) e capturados depois
- **Justificativa**: Permitir validações antes de captura definitiva
- **Implementação**:
  ```ruby
  payment.create(capture: false) # authorized
  payment.capture! # paid
  ```

---

### **2. Assinaturas (Subscriptions)**

#### **RN-101: Ciclo de Cobrança**
- **Regra**: Primeira cobrança ao criar assinatura, depois no início de cada período
- **Justificativa**: Garantir pagamento antecipado
- **Implementação**: `current_period_start` = hoje, gera invoice imediata

#### **RN-102: Dunning Automático**
- **Regra**: Falha de pagamento dispara dunning (T+0, T+2, T+7)
- **Justificativa**: Recuperar pagamentos falhados antes de cancelar
- **Política**:
  - T+0: Retry imediato
  - T+2: Retry após 2 dias + notificação
  - T+7: Retry após 7 dias + notificação urgente
  - Se todas falharem: `subscription.status = canceled`

#### **RN-103: Cancelamento**
- **Regra**: Cancelamento mantém acesso até fim do período pago
- **Justificativa**: Cliente pagou pelo período completo
- **Implementação**:
  ```ruby
  subscription.cancel! # status = canceled
  # Acesso até current_period_end
  ```

#### **RN-104: Reativação**
- **Regra**: Apenas assinaturas `canceled` podem ser reativadas (não `expired`)
- **Justificativa**: `expired` indica fim natural do contrato
- **Implementação**:
  ```ruby
  subscription.reactivate! if subscription.canceled?
  ```

---

### **3. Clientes (Customers)**

#### **RN-201: Email Único por Tenant**
- **Regra**: Email deve ser único dentro do tenant
- **Justificativa**: Evitar duplicação de clientes
- **Implementação**: `validates :email, uniqueness: { scope: :tenant_id }`

#### **RN-202: CPF/CNPJ Válido**
- **Regra**: Validação de dígitos verificadores de CPF/CNPJ brasileiro
- **Justificativa**: Compliance fiscal
- **Implementação**: Custom validator `CpfCnpjValidator`

#### **RN-203: Método de Pagamento Padrão**
- **Regra**: Apenas um payment method pode ser `default: true` por cliente
- **Justificativa**: Simplificar cobrança automática
- **Implementação**: Callback que remove `default` dos demais ao marcar novo

---

### **4. Planos (Plans)**

#### **RN-301: Código Único**
- **Regra**: Código do plano único por tenant
- **Justificativa**: Referência estável entre sistemas
- **Implementação**: `validates :code, uniqueness: { scope: :tenant_id }`

#### **RN-302: Plano Inativo**
- **Regra**: Planos inativos não aparecem para novas assinaturas
- **Justificativa**: Descontinuar planos sem afetar assinaturas existentes
- **Implementação**:
  ```ruby
  scope :active, -> { where(active: true) }
  # Assinaturas existentes continuam funcionando
  ```

---

## 🔒 Invariantes

### **Definição**
Invariantes são condições que **SEMPRE** devem ser verdadeiras para um agregado estar em estado válido.

### **1. Payment Invariants**

```ruby
# INV-001: Amount sempre positivo
amount_cents > 0

# INV-002: Pertence a exatamente um tenant
tenant_id.present?

# INV-003: External ID único por (tenant, product)
Payment.where(tenant_id: X, product_id: Y, external_id: Z).count <= 1

# INV-004: Status final não pode mudar
if status.in?(['paid', 'failed', 'refunded', 'canceled'])
  status_was == status  # Não pode mudar
end

# INV-005: Refund não pode exceder valor original
refunded_amount_cents <= amount_cents
```

### **2. Subscription Invariants**

```ruby
# INV-101: Período válido
current_period_end > current_period_start

# INV-102: Apenas um plano por assinatura
plan_id.present?

# INV-103: Assinatura ativa tem payment method
if status == 'active'
  payment_method_id.present?
end

# INV-104: Dunning apenas em past_due
if dunning_attempts.any?
  status == 'past_due'
end
```

### **3. Invoice Invariants**

```ruby
# INV-201: Pertence a uma assinatura
subscription_id.present?

# INV-202: Amount positivo
amount_cents > 0

# INV-203: Due date futuro ou presente (ao criar)
due_date >= Date.today  # ao criar

# INV-204: Invoice paga não pode ser modificada
if status == 'paid'
  readonly?  # Imutável
end
```

### **4. Customer Invariants**

```ruby
# INV-301: Email válido
email.match?(URI::MailTo::EMAIL_REGEXP)

# INV-302: Apenas um payment method default
payment_methods.where(default: true).count <= 1

# INV-303: Gateway customer ID quando sincronizado
if gateway_customer_id.present?
  gateway_provider.present?
end
```

---

## 📊 Estatísticas do Domain Model

### **Contadores**

| Categoria | Quantidade |
|-----------|------------|
| **Aggregate Roots** | 7 |
| **Entities** | 13 |
| **Value Objects** | 2 |
| **Status Types** | 4 |
| **Regras de Negócio** | 12 |
| **Invariantes** | 14 |
| **Transições de Estado** | 25+ |

### **Complexidade**

| Agregado | Relacionamentos | Estados | Complexidade |
|----------|-----------------|---------|--------------|
| Customer | 3 (has_many) | - | Baixa |
| Payment | 4 (belongs_to) + 1 (has_many) | 7 estados | Alta |
| Subscription | 5 (belongs_to) + 2 (has_many) | 5 estados | Muito Alta |
| Invoice | 2 (belongs_to) | 5 estados | Média |
| Plan | 1 (belongs_to) + 1 (has_many) | - | Baixa |

---

## 🔗 Referências

- [Domain-Driven Design - Eric Evans](https://www.domainlanguage.com/ddd/)
- [Implementing Domain-Driven Design - Vaughn Vernon](https://vaughnvernon.com/)
- [Aggregates in DDD](https://martinfowler.com/bliki/DDD_Aggregate.html)
- [Value Objects](https://martinfowler.com/bliki/ValueObject.html)

---

**Última atualização**: 2025-10-30
