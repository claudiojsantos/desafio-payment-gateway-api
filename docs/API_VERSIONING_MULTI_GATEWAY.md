# Versionamento e Estruturação de Rotas para Multi-Gateway

> Explicação técnica de como o projeto implementa **versionamento de API** e **estruturação de rotas** pensando no acoplamento futuro com múltiplos gateways de pagamento (Pagar.me, Stripe, Adyen, MercadoPago).

---

## ⚠️ Nota Importante: Implementado vs. Proposto

Este documento descreve tanto **o que já está implementado** quanto **o que é proposto para o futuro**. Para clareza:

| Feature | Status | Localização |
|---------|--------|-------------|
| ✅ **Accept Header Versioning** | **Implementado** | [api_versioning.rb](../app/controllers/concerns/api_versioning.rb) |
| ✅ **Namespace Api::V1** | **Implementado** | [routes.rb](../config/routes.rb), [app/controllers/api/v1/](../app/controllers/api/v1/) |
| ✅ **Gateway Provider Field** | **Implementado** | Schema DB (customers, payments, subscriptions, payment_methods) |
| ✅ **Check Constraints** | **Implementado** | [schema.rb](../db/schema.rb) - validação de gateways suportados |
| ✅ **Webhooks Segregados** | **Implementado** | [webhooks_controller.rb](../app/controllers/webhooks_controller.rb) |
| ✅ **GatewaySyncable Concern** | **Implementado** | [gateway_syncable.rb](../app/models/concerns/gateway_syncable.rb) |
| 📋 **Ports/Adapters** | **Proposto** | Diretórios `app/ports/`, `app/adapters/` não existem |
| 📋 **GatewayFactory** | **Proposto** | Classe `app/factories/gateway_factory.rb` não existe |
| 📋 **Adapters Reais** | **Proposto** | Apenas simulação de gateway implementada |

**Legenda:**

- ✅ **Implementado**: Código funcional no projeto
- 📋 **Proposto**: Design pattern recomendado para futuro (exemplos neste doc)

---

## 📋 Índice

- [⚠️ Nota Importante: Implementado vs. Proposto](#️-nota-importante-implementado-vs-proposto)
- [Visão Geral](#visão-geral)
  - [Resposta Direta](#resposta-direta)
- [Estratégia de Versionamento](#estratégia-de-versionamento)
  - [1. Accept Header Versioning (Implementado)](#1-accept-header-versioning-implementado)
  - [2. Configuração Centralizada](#2-configuração-centralizada)
  - [3. Concern de Versionamento](#3-concern-de-versionamento)
  - [4. Estrutura de Controllers por Versão](#4-estrutura-de-controllers-por-versão)
- [Estrutura de Rotas Multi-Gateway](#estrutura-de-rotas-multi-gateway)
  - [1. Rotas Públicas (API REST)](#1-rotas-públicas-api-rest)
  - [2. Design Principles (Multi-Gateway)](#2-design-principles-multi-gateway)
- [Arquitetura Agnóstica a Gateway](#arquitetura-agnóstica-a-gateway)
  - [1. Port/Adapter Pattern (Hexagonal)](#1-portadapter-pattern-hexagonal)
  - [2. Gateway Port (Interface) - Proposto](#2-gateway-port-interface---proposto)
  - [3. Gateway Factory (Strategy Selection) - Proposto](#3-gateway-factory-strategy-selection---proposto)
  - [4. Adapter Implementation Example - Proposto](#4-adapter-implementation-example---proposto)
- [Migração de Versões](#migração-de-versões)
  - [Cenário: Migrar de v1 para v2](#cenário-migrar-de-v1-para-v2)
  - [Estratégia de Migração](#estratégia-de-migração)
  - [Resumo da Arquitetura](#resumo-da-arquitetura)
  - [O Projeto Está Pronto para Multi-Gateway?](#o-projeto-está-pronto-para-multi-gateway)
- [Referências](#referências)

---

## Visão Geral

### Resposta Direta

O projeto implementa **versionamento via Accept Header** (seguindo padrão REST maduro) e **arquitetura agnóstica a gateway** usando:

**✅ Implementado (Funcional):**

1. **Accept Header Versioning** - `Accept: application/vnd.hospedin.billing.v1+json`
2. **Namespace por versão** - `Api::V1` (futuro: `Api::V2`)
3. **Rotas desacopladas de gateway** - Cliente não especifica gateway na URL
4. **Webhooks segregados por gateway** - `/webhooks/pagarme`, `/webhooks/stripe`, `/webhooks/adyen`, `/webhooks/mercadopago`
5. **Gateway Provider field** - `gateway_provider` em todas entidades (customers, payments, subscriptions, payment_methods)
6. **Check Constraints** - Validação de gateways suportados no banco de dados

**📋 Proposto (Design Pattern para Futuro):**

1. **Factory Pattern** - Seleção dinâmica de adapter via `GatewayFactory` (não implementado)
2. **Port/Adapter Pattern** - Interface abstrata e adapters específicos por gateway (não implementado)

---

## Estratégia de Versionamento

### 1. Accept Header Versioning (Implementado)

**Por que Accept Header ao invés de URL?**

| Método | Exemplo | Prós | Contras |
|--------|---------|------|---------|
| **Accept Header** ✅ | `Accept: application/vnd.hospedin.billing.v1+json` | Segue REST puro, URLs limpas, fácil deprecação | Requer cliente configurar header |
| URL Path | `/api/v1/charges` | Simples, visível na URL | URLs mudam, cache complexo |
| Query Param | `/api/charges?version=1` | Simples | Não semântico, cache ruim |
| Custom Header | `X-API-Version: 1` | Flexível | Não padrão REST |

**Decisão:** Accept Header (padrão REST maduro, seguido por GitHub, Stripe, Twilio)

---

### 2. Configuração Centralizada

**Arquivo:** [config/initializers/api_config.rb](../config/initializers/api_config.rb)

**Benefícios:**
- ✅ Configurável via ENV (sandbox vs. production)
- ✅ Validação automática ao inicializar app
- ✅ Suporte a múltiplas versões simultâneas
- ✅ Vendor prefix customizável por cliente

---

### 3. Concern de Versionamento

**Arquivo:** [app/controllers/concerns/api_versioning.rb](../app/controllers/concerns/api_versioning.rb)

**Features:**
- ✅ Extração automática de versão do Accept header
- ✅ Validação de versão suportada
- ✅ Validação de match entre versão solicitada e controller
- ✅ Fallback para v1 se não especificado
- ✅ Erros RFC 7807 padronizados

---

### 4. Estrutura de Controllers por Versão

**Namespace hierárquico:**

```
app/controllers/
├── api/
│   └── v1/
│       ├── base_controller.rb       # Herança comum
│       ├── customers_controller.rb
│       ├── charges_controller.rb
│       ├── subscriptions_controller.rb
│       └── ...
└── webhooks_controller.rb            # Gateway-specific
```

---

## Estrutura de Rotas Multi-Gateway

### 1. Rotas Públicas (API REST)

**Arquivo:** [config/routes.rb](../config/routes.rb)

---

### 2. Design Principles (Multi-Gateway)

#### Princípio 1: **Cliente Não Escolhe Gateway na URL**

❌ **RUIM (acoplado):**
```
POST /api/v1/pagarme/charges     # Acoplamento forte
POST /api/v1/stripe/charges      # Cliente precisa saber gateway
```

✅ **BOM (desacoplado):**
```
POST /api/v1/charges
Headers:
  X-Tenant-Id: 1
  X-Product-Code: PMS
Body:
  {
    "gateway_provider": "pagarme",  # Cliente escolhe aqui
    "amount": 25990,
    ...
  }
```

**Por quê?**
- Cliente não precisa alterar código ao trocar gateway
- Mesma URL serve múltiplos gateways
- Facilita A/B testing de gateways
- Facilita migração gradual (Strangler Pattern)

---

#### Princípio 2: **Webhooks Segregados por Gateway**

✅ **CORRETO (segregado):**
```
POST /webhooks/pagarme      # Recebe eventos do Pagar.me
POST /webhooks/stripe       # Recebe eventos do Stripe
POST /webhooks/adyen        # Recebe eventos do Adyen
POST /webhooks/mercadopago  # Recebe eventos do MercadoPago
```

**Por quê?**
- Cada gateway tem formato diferente de payload
- Assinaturas de segurança diferentes (HMAC, JWT, etc.)
- Permite rate limiting diferenciado por gateway
- Facilita debugging e monitoramento

---

#### Princípio 3: **Gateway Provider Field em Todas Entidades**

## Arquitetura Agnóstica a Gateway

### 1. Port/Adapter Pattern (Hexagonal)

```
┌─────────────────────────────────────────────────────────────┐
│                     API REST (v1)                           │
│  POST /v1/charges                                           │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│              Charges::CreateService                         │
│  (Domain logic - gateway agnostic)                          │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│              GatewayFactory.for(provider)                   │
│  (Seleciona adapter dinamicamente)                          │
└────────────────────┬────────────────────────────────────────┘
                     │
        ┌────────────┼────────────┬────────────┐
        │            │            │            │
        ▼            ▼            ▼            ▼
┌─────────────┐ ┌─────────┐ ┌─────────┐ ┌──────────────┐
│   Pagar.me  │ │ Stripe  │ │  Adyen  │ │ MercadoPago  │
│   Adapter   │ │ Adapter │ │ Adapter │ │   Adapter    │
└─────────────┘ └─────────┘ └─────────┘ └──────────────┘
```

---

### 2. Gateway Port (Interface) - Proposto

**⚠️ Nota:** Esta seção descreve código **proposto/futuro**. O diretório `app/ports/` não existe no projeto atual.

**Arquivo proposto:** `app/ports/payments_gateway_port.rb`

---

### 3. Gateway Factory (Strategy Selection) - Proposto

**⚠️ Nota:** Esta seção descreve código **proposto/futuro**. O arquivo `app/factories/gateway_factory.rb` não existe no projeto atual.

**Arquivo proposto:** `app/factories/gateway_factory.rb`

---

### 4. Adapter Implementation Example - Proposto

**⚠️ Nota:** Esta seção descreve código **proposto/futuro**. O diretório `app/adapters/` não existe no projeto atual. Apenas simulação de gateway está implementada.

**Arquivo proposto:** `app/adapters/pagarme/client.rb`

---

## Migração de Versões

### Cenário: Migrar de v1 para v2

**Motivação:** Adicionar campo `installments` em charges

#### v1 (Atual)

```bash
POST /api/v1/charges
Accept: application/vnd.hospedin.billing.v1+json
{
  "amount_cents": 25990,
  "customer_id": 42
}
```

#### v2 (Nova)

```bash
POST /api/v2/charges
Accept: application/vnd.hospedin.billing.v2+json
{
  "amount_cents": 25990,
  "customer_id": 42,
  "installments": 3  // Novo campo
}
```

---

### Estratégia de Migração

**1. Criar namespace v2:**

```ruby
# app/controllers/api/v2/base_controller.rb
module Api
  module V2
    class BaseController < Api::V1::BaseController
      api_version 2  # Override
    end
  end
end

# app/controllers/api/v2/charges_controller.rb
module Api
  module V2
    class ChargesController < BaseController
      def create
        # Nova lógica com installments
        result = Charges::CreateServiceV2.new.call(params: charge_params)
        handle_result(result, success_status: :created, serializer: ChargeSerializer)
      end

      private

      def charge_params
        params.require(:charge).permit(
          :amount_cents, :customer_id, :installments  # Novo campo
        )
      end
    end
  end
end
```

**2. Atualizar config:**

```ruby
# config/initializers/api_config.rb
SUPPORTED_VERSIONS = [1, 2].freeze  # Suporta ambas
```

**3. Atualizar rotas:**

```ruby
# config/routes.rb
namespace :api do
  namespace :v1 do
    resources :charges, only: [:index, :show, :create]
  end

  namespace :v2 do
    resources :charges, only: [:index, :show, :create]  # Nova versão
  end
end
```

### Resumo da Arquitetura

| Aspecto | Implementação | Benefício |
|---------|---------------|-----------|
| **Versionamento** | Accept Header (`application/vnd.hospedin.billing.v1+json`) | URLs estáveis, fácil deprecação |
| **Rotas** | Gateway-agnostic (`/charges` ao invés de `/pagarme/charges`) | Cliente não muda código ao trocar gateway |
| **Webhooks** | Segregados (`/webhooks/pagarme`, `/webhooks/stripe`) | Rate limiting e debugging por gateway |
| **Schema** | `gateway_provider` field | Zero refatoração ao adicionar gateways |
| **Adapters** | Port/Adapter + Factory | Adicionar gateway = 1 novo arquivo |
| **Status** | Mapeamento canônico | Status unificado independente do gateway |

---

### O Projeto Está Pronto para Multi-Gateway?

✅ **Sim (Fundação 100% pronta, Implementação 25% pronta)**

**O que já existe (Implementado no Código):**

- ✅ Schema agnóstico a gateway (`gateway_provider` field em 4 tabelas)
- ✅ Check constraints validando gateways suportados (SQL)
- ✅ Versionamento via Accept Header (api_versioning.rb)
- ✅ Namespace Api::V1 (rotas + controllers)
- ✅ Webhooks segregados por gateway (4 endpoints)
- ✅ Status canônicos (gateway_status_mappings table)
- ✅ GatewaySyncable concern
- ✅ Simulação de gateway (sync/async)

**O que falta (75% - Proposto neste Documento):**

- ⚠️ Diretório `app/ports/` com interface abstrata
- ⚠️ Diretório `app/adapters/` com implementações por gateway
- ⚠️ Diretório `app/factories/` com GatewayFactory
- ⚠️ Adapters reais (Pagar.me, Stripe, Adyen, MercadoPago)
- ⚠️ Health checks de gateway
- ⚠️ Fallback automático
- ⚠️ Métricas por gateway (Prometheus/Grafana)

**Quando implementar Ports/Adapters/Factory, adicionar novo gateway requer:**

1. Criar `app/adapters/<gateway>/client.rb` (~200 linhas)
2. Adicionar case em `GatewayFactory.for()` (1 linha)
3. Webhook endpoint já existe em routes.rb ✅
4. Seeds de status mapping (SQL)

---

## Referências

### ✅ Código Implementado

- **Models**: [app/models/](../app/models/)
- **Rotas**: [config/routes.rb](../config/routes.rb)
- **Versionamento**: [app/controllers/concerns/api_versioning.rb](../app/controllers/concerns/api_versioning.rb)
- **Config API**: [config/initializers/api_config.rb](../config/initializers/api_config.rb)
- **Controllers v1**: [app/controllers/api/v1/](../app/controllers/api/v1/)
- **Webhooks**: [app/controllers/webhooks_controller.rb](../app/controllers/webhooks_controller.rb)
- **GatewaySyncable**: [app/models/concerns/gateway_syncable.rb](../app/models/concerns/gateway_syncable.rb)
- **Schema**: [db/schema.rb](../db/schema.rb)

### 📋 Código Proposto (Não Implementado)

- **Ports**: `app/ports/payments_gateway_port.rb` - **não existe**
- **Factory**: `app/factories/gateway_factory.rb` - **não existe**
- **Adapters**: `app/adapters/<gateway>/client.rb` - **não existe**

---

**Documento criado em:** 2025-01-30
**Versão:** 1.0
**Última atualização:** 2025-01-30
