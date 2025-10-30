# API REST - Estrutura e Design

> Documento técnico detalhando a arquitetura, estrutura e design decisions da API REST do Payment Gateway.

---

## 📋 Índice

1. [Visão Geral](#visão-geral)
2. [Arquitetura de Camadas](#arquitetura-de-camadas)
3. [Estrutura de Diretórios](#estrutura-de-diretórios)
4. [Fluxo de Request/Response](#fluxo-de-requestresponse)
5. [Padrões de Design](#padrões-de-design)
6. [Concerns Compartilhados](#concerns-compartilhados)
7. [Error Handling (RFC 7807)](#error-handling-rfc-7807)
8. [Versionamento de API](#versionamento-de-api)
9. [Endpoints Disponíveis](#endpoints-disponíveis)
10. [Exemplos Práticos](#exemplos-práticos)

---

## 🎯 Visão Geral

A API REST foi estruturada seguindo princípios modernos de arquitetura de software:

- **Clean Architecture** - Separação clara entre camadas
- **Hexagonal Architecture** - Desacoplamento via Ports & Adapters
- **DDD-lite** - Domain-Driven Design simplificado
- **SOLID Principles** - Especialmente Single Responsibility e Dependency Inversion
- **REST Level 2** - Uso correto de HTTP verbs, status codes e recursos


### Características Principais

✅ **API-only** - Rails em modo API (sem views)

✅ **Multi-tenant** - Isolamento via `X-Tenant-Id` header

✅ **Multi-produto** - Suporte a múltiplos produtos via `X-Product-Code`

✅ **Idempotência** - Via `Idempotency-Key` header + Redis

✅ **Paginação cursor-based** - Performance constante (O(1))

✅ **Internacionalização** - pt-BR e en via `Accept-Language`

✅ **Error handling padronizado** - RFC 7807 Problem Details

✅ **Versionamento** - Via `Accept` header (não na URL)

---

## 🏗️ Arquitetura de Camadas

```
┌─────────────────────────────────────────────────────────────────┐
│                         CLIENT LAYER                            │
│  (PMS, Motor de Reservas, Channel Manager)                      │
└────────────────────────────┬────────────────────────────────────┘
                             │ HTTP REST API
                             │ Headers: X-Tenant-Id, X-Product-Code
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                    PRESENTATION LAYER                           │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ app/controllers/api/v1/                                 │    │
│  │  - base_controller.rb (comum a todos)                   │    │
│  │  - customers_controller.rb                              │    │
│  │  - payment_methods_controller.rb                        │    │
│  │  - plans_controller.rb                                  │    │
│  │  - charges_controller.rb                                │    │
│  │  - subscriptions_controller.rb                          │    │
│  │  - invoices_controller.rb                               │    │
│  └─────────────────────────────────────────────────────────┘    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Concerns:                                               │    │
│  │  - ApiErrorHandling (RFC 7807)                          │    │
│  │  - ApiPagination (cursor-based)                         │    │
│  │  - ApiVersioning (Accept header)                        │    │
│  │  - Idempotent (Redis-backed)                            │    │
│  └─────────────────────────────────────────────────────────┘    │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                     APPLICATION LAYER                           │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ app/services/                                           │    │
│  │  - customers/                                           │    │
│  │    - create_service.rb                                  │    │
│  │    - update_service.rb                                  │    │
│  │  - payment_methods/                                     │    │
│  │    - create_service.rb                                  │    │
│  │    - destroy_service.rb                                 │    │
│  │  - charges/                                             │    │
│  │    - create_service.rb                                  │    │
│  │    - capture_service.rb                                 │    │
│  │    - refund_service.rb                                  │    │
│  │  - subscriptions/                                       │    │
│  │    - create_service.rb                                  │    │
│  │    - update_service.rb                                  │    │
│  │    - cancel_service.rb                                  │    │
│  │    - reactivate_service.rb                              │    │
│  └─────────────────────────────────────────────────────────┘    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ lib/result.rb (Result Monad)                            │    │
│  │  - Result.success(value: data)                          │    │
│  │  - Result.failure(error: message)                       │    │
│  └─────────────────────────────────────────────────────────┘    │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                       DOMAIN LAYER                              │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ app/models/                                             │    │
│  │  - customer.rb                                          │    │
│  │  - payment_method.rb                                    │    │
│  │  - payment.rb                                           │    │
│  │  - subscription.rb                                      │    │
│  │  - invoice.rb                                           │    │
│  │  - plan.rb                                              │    │
│  │  - product.rb                                           │    │
│  └─────────────────────────────────────────────────────────┘    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Concerns:                                               │    │
│  │  - BrazilianDocument (CPF/CNPJ validation)              │    │
│  │  - Categorizable (category comparison)                  │    │
│  │  - GatewayConfiguration (gateway settings)              │    │
│  │  - GatewaySyncable (gateway_id field)                   │    │
│  │  - IntervalQueries (plan interval scopes)               │    │
│  │  - MetadataStorage (JSONB)                              │    │
│  │  - Normalizable (data normalization)                    │    │
│  │  - PlanPricing (price calculations)                     │    │
│  │  - Statusable (status models behavior)                  │    │
│  │  - StatusCheckable (status predicates)                  │    │
│  │  - Tenantable (multi-tenancy)                           │    │
│  │  - Versionable (model versioning)                       │    │
│  └─────────────────────────────────────────────────────────┘    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ app/validators/                                         │    │
│  │  - category_validator.rb (custom validations)           │    │
│  │  - document_validator.rb (CPF/CNPJ)                     │    │
│  │  - email_validator.rb                                   │    │
│  │  - gateway_provider_validator.rb                        │    │
│  │  - interval_validator.rb                                │    │
│  │  - money_validator.rb                                   │    │
│  │  - phone_validator.rb                                   │    │
│  └─────────────────────────────────────────────────────────┘    │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                   INFRASTRUCTURE LAYER                          │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Database (PostgreSQL)                                   │    │
│  │  - Multi-tenant schemas                                 │    │
│  │  - JSONB for flexible metadata                          │    │
│  │  - Indexes for performance                              │    │
│  └─────────────────────────────────────────────────────────┘    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Cache/Queue (Redis)                                     │    │
│  │  - Idempotency keys (24h TTL)                           │    │
│  │  - Sidekiq queues                                       │    │
│  └─────────────────────────────────────────────────────────┘    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Background Jobs (Sidekiq)                               │    │
│  │  - app/jobs/simulate_webhook_job.rb                     │    │
│  │  - app/controllers/webhooks_controller.rb               │    │
│  └─────────────────────────────────────────────────────────┘    │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Gateway Adapters (Ports & Adapters)                     │    │
│  │  - lib/webhook_simulator.rb (simulated)                 │    │
│  │  - Future: adapters/pagarme/client.rb                   │    │
│  └─────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────┘
```

---

## 📁 Estrutura de Diretórios

```
app/
├── controllers/
│   ├── concerns/
│   │   ├── api_error_handling.rb       # RFC 7807 error responses
│   │   ├── api_pagination.rb           # Cursor-based pagination
│   │   ├── api_versioning.rb           # Accept header versioning
│   │   └── idempotent.rb               # Redis-backed idempotency
│   ├── api/
│   │   └── v1/
│   │       ├── base_controller.rb      # Base para todos controllers
│   │       ├── customers_controller.rb
│   │       ├── payment_methods_controller.rb
│   │       ├── plans_controller.rb
│   │       ├── charges_controller.rb
│   │       ├── subscriptions_controller.rb
│   │       └── invoices_controller.rb
│   └── webhooks_controller.rb          # Processa webhooks simulados
│
├── models/
│   ├── concerns/
│   │   ├── brazilian_document.rb       # CPF/CNPJ validation
│   │   ├── categorizable.rb            # Category comparison
│   │   ├── gateway_configuration.rb    # Gateway settings
│   │   ├── gateway_syncable.rb         # Gateway ID management
│   │   ├── interval_queries.rb         # Plan interval scopes
│   │   ├── metadata_storage.rb         # JSONB metadata
│   │   ├── normalizable.rb             # Data normalization
│   │   ├── plan_pricing.rb             # Price calculations
│   │   ├── statusable.rb               # Status models behavior
│   │   ├── status_checkable.rb         # Status predicates
│   │   ├── tenantable.rb               # Multi-tenancy
│   │   └── versionable.rb              # Model versioning
│   ├── customer.rb
│   ├── payment_method.rb
│   ├── payment.rb
│   ├── subscription.rb
│   ├── invoice.rb
│   ├── plan.rb
│   └── product.rb
│
├── services/
│   ├── customers/
│   │   ├── create_service.rb
│   │   └── update_service.rb
│   ├── payment_methods/
│   │   ├── create_service.rb
│   │   └── destroy_service.rb
│   ├── charges/
│   │   ├── create_service.rb
│   │   ├── capture_service.rb
│   │   └── refund_service.rb
│   └── subscriptions/
│       ├── create_service.rb
│       ├── update_service.rb
│       ├── cancel_service.rb
│       └── reactivate_service.rb
│
├── serializers/
│   ├── customer_serializer.rb
│   ├── payment_method_serializer.rb
│   ├── plan_serializer.rb
│   ├── charge_serializer.rb
│   ├── subscription_serializer.rb
│   └── invoice_serializer.rb
│
├── validators/
│   ├── category_validator.rb
│   ├── document_validator.rb
│   ├── email_validator.rb
│   ├── gateway_provider_validator.rb
│   ├── interval_validator.rb
│   ├── money_validator.rb
│   └── phone_validator.rb
│
└── jobs/
    └── simulate_webhook_job.rb

lib/
├── result.rb                           # Result Monad
└── webhook_simulator.rb                # Webhook simulation utility

config/
├── routes.rb                           # API routes
├── initializers/
│   └── sidekiq.rb                      # Sidekiq config
└── sidekiq.yml                         # Sidekiq queues
```

---

## 🔄 Fluxo de Request/Response

### **Diagrama de Sequência - Request Completo**

```mermaid
sequenceDiagram
    participant Client
    participant Router
    participant Controller
    participant Service
    participant Model
    participant Database
    participant Serializer

    Client->>Router: POST /api/v1/charges
    Note over Client: Headers: X-Tenant-Id, X-Product-Code, Idempotency-Key

    Router->>Controller: ChargesController#create

    Controller->>Controller: Validate headers (tenant, product)
    Controller->>Controller: Check idempotency (Redis)

    alt Idempotent request (duplicate)
        Controller-->>Client: 200 OK (cached response)
    else New request
        Controller->>Service: Charges::CreateService.call(params)

        Service->>Service: Validate business rules
        Service->>Model: Payment.new(attrs)
        Model->>Model: Validate attributes
        Model->>Database: INSERT INTO payments
        Database-->>Model: Record created
        Model-->>Service: Payment object

        Service->>Service: Simulate gateway (if enabled)
        Service-->>Controller: Result.success(value: payment)

        Controller->>Serializer: ChargeSerializer.new(payment)
        Serializer-->>Controller: JSON response

        Controller->>Controller: Cache response (Redis)
        Controller-->>Client: 201 Created + JSON
    end
```

---

## 🎨 Padrões de Design

### **1. Service Objects (Command Pattern)**

**Propósito**: Encapsular lógica de negócio complexa

**Benefícios**:
- ✅ Controllers magros (thin controllers)
- ✅ Testabilidade isolada
- ✅ Reutilização de lógica
- ✅ Single Responsibility Principle

### **2. Result Monad**

**Propósito**: Tratamento funcional de sucesso/erro sem exceptions

**Benefícios**:
- ✅ Fluxo explícito de sucesso/erro
- ✅ Evita exceptions para controle de fluxo
- ✅ Composição de operações (map, flat_map)
- ✅ Type-safe (Ruby 3.4 com Sorbet)

### **3. PORO Serializers**

**Propósito**: Controle total sobre representação JSON

**Benefícios**:
- ✅ Sem magic (explícito)
- ✅ Fácil customização
- ✅ Performance (sem overhead de gems)
- ✅ Versionamento fácil

### **4. Concerns (Mixins)**

**Propósito**: Compartilhar comportamento entre classes

**Benefícios**:
- ✅ DRY (Don't Repeat Yourself)
- ✅ Comportamento compartilhado
- ✅ Fácil manutenção
- ✅ Testável isoladamente

---

## ⚠️ Error Handling (RFC 7807)

### **Formato Padrão**

Todos os erros seguem [RFC 7807 - Problem Details for HTTP APIs](https://tools.ietf.org/html/rfc7807):

### **Tipos de Erro Implementados**

| HTTP Status | Type | Title |
|-------------|------|-------|
| 400 | `bad_request` | Bad Request |
| 401 | `unauthorized` | Unauthorized |
| 403 | `forbidden` | Forbidden |
| 404 | `not_found` | Not Found |
| 409 | `conflict` | Conflict (idempotency) |
| 422 | `validation` | Validation Error |
| 500 | `server_error` | Internal Server Error |

---

## 🔢 Versionamento de API

### **Via Accept Header** (não na URL)

**Correto** ✅:
```bash
GET /api/v1/charges
Accept: application/vnd.hospedin.billing.v1+json
```

**Incorreto** ❌:
```bash
GET /api/v1/charges  # Versão na URL (menos flexível)
```

---

## 📋 Endpoints Disponíveis

### **Recursos e Operações**

| Recurso | Endpoint | Métodos | Descrição |
|---------|----------|---------|-----------|
| **Customers** | `/api/v1/customers` | GET, POST, PATCH | Gerenciar clientes |
| **Payment Methods** | `/api/v1/payment_methods` | GET, POST, DELETE | Gerenciar métodos de pagamento |
| **Plans** | `/api/v1/plans` | GET | Listar planos (read-only) |
| **Charges** | `/api/v1/charges` | GET, POST | Pagamentos avulsos |
| | `/api/v1/charges/:id/capture` | POST | Capturar autorização |
| | `/api/v1/charges/:id/refund` | POST | Estornar pagamento |
| **Subscriptions** | `/api/v1/subscriptions` | GET, POST, PATCH | Assinaturas recorrentes |
| | `/api/v1/subscriptions/:id/cancel` | POST | Cancelar assinatura |
| | `/api/v1/subscriptions/:id/reactivate` | POST | Reativar assinatura |
| **Invoices** | `/api/v1/invoices` | GET | Listar faturas (read-only) |
| **Webhooks** | `/webhooks/pagarme` | POST | Receber webhooks Pagar.me |
| | `/webhooks/stripe` | POST | Receber webhooks Stripe |
| | `/webhooks/adyen` | POST | Receber webhooks Adyen |

### **Headers Obrigatórios**

Todos os endpoints requerem:

```bash
X-Tenant-Id: 1           # Identificador do tenant
X-Product-Code: PMS      # Código do produto (PMS|RES|CHN)
Content-Type: application/json
```

Endpoints de mutação (POST/PUT/PATCH) requerem também:

```bash
Idempotency-Key: <uuid>  # Chave de idempotência
```

Opcional (internacionalização):

```bash
Accept-Language: pt-BR   # Locale preferido (pt-BR|en)
```

---

## 🔐 Segurança e Performance

### **Segurança Implementada**

- ✅ **Multi-tenancy** - Isolamento total via tenant_id
- ✅ **Idempotência** - Previne processamento duplicado
- ✅ **Strong Parameters** - Whitelisting de parâmetros
- ✅ **CSRF Protection** - Disabled para API-only
- ✅ **CORS** - Configurável via Rack::CORS
- ✅ **Rate Limiting** - Via Rack::Attack (configurável)
- ✅ **SQL Injection** - Prevenido por Active Record
- ✅ **Sensitive Data** - Nunca expor tokens/senhas em serializers

### **Performance**

- ✅ **Cursor-based pagination** - O(1) performance
- ✅ **Database indexes** - Em campos de busca/ordenação
- ✅ **Redis caching** - Idempotency keys, session
- ✅ **N+1 queries** - Prevenido via includes/joins
- ✅ **Background jobs** - Operações pesadas via Sidekiq
- ✅ **Connection pooling** - PostgreSQL e Redis

---

## 📚 Referências

- [Rails API-only Applications](https://guides.rubyonrails.org/api_app.html)
- [RFC 7807 - Problem Details](https://tools.ietf.org/html/rfc7807)
- [Hexagonal Architecture](https://alistair.cockburn.us/hexagonal-architecture/)
- [RESTful API Design](https://restfulapi.net/)
- [Service Objects Pattern](https://www.toptal.com/ruby-on-rails/rails-service-objects-tutorial)

---

**Última atualização**: 2025-10-30
