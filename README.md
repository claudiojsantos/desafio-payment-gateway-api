# Challenge Payment Gateway API

> API REST de gateway de pagamentos unificado construída com Ruby on Rails 8, projetada para centralizar operações de cobrança com suporte multi-gateway, multi-tenant e multi-produto.

[![Ruby](https://img.shields.io/badge/Ruby-3.4.5-red.svg)](https://www.ruby-lang.org/)
[![Rails](https://img.shields.io/badge/Rails-8.0.3-red.svg)](https://rubyonrails.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-14%2B-blue.svg)](https://www.postgresql.org/)
[![Redis](https://img.shields.io/badge/Redis-6.2.17%2B-red.svg)](https://redis.io/)
[![Sidekiq](https://img.shields.io/badge/Sidekiq-7.3.9-orange.svg)](https://sidekiq.org/)

---

## 📋 Sobre o Projeto

Este projeto é uma **API de Gateway de Pagamentos** desenvolvida como parte de um desafio técnico, com foco em:

- **Unificação de cobranças** - Centralizar múltiplos gateways em uma única API
- **Multi-gateway** - Suporte a Pagar.me (principal), com arquitetura preparada para Stripe, Adyen, MercadoPago
- **Multi-tenant** - Isolamento de dados por tenant via `X-Tenant-Id` header
- **Multi-produto** - Suporta PMS, Motor de Reservas (RES), Channel via `X-Product-Code` header
- **Pagamentos avulsos e recorrentes** - Charges (one-time) e Subscriptions (recurring)
- **Simulação de Gateway** - Modos SYNC e ASYNC para desenvolvimento sem integração real

---

## 🎯 Objetivo do Desafio

Construir uma API REST robusta e escalável que:

1. ✅ Centralize operações de cobrança de múltiplos produtos
2. ✅ Suporte múltiplos gateways de pagamento (começando com Pagar.me)
3. ✅ Seja extensível para novos gateways sem refatoração de schema
4. ✅ Implemente padrões de arquitetura moderna (Hexagonal, DDD-lite, Event-driven)
5. ✅ Tenha simulação completa de gateway para desenvolvimento/testes

---

## 🚀 Quick Start

```bash
# 1. Clonar repositório
git clone <repository-url>
cd challenge-payment-gateway-api

# 2. Instalar dependências
bundle install

# 3. Configurar environment
cp .env.example .env

# 4. Setup banco de dados
bin/rails db:create db:migrate db:seed

# 5. Iniciar Redis (via Docker)
docker run -d -p 6379:6379 redis:6.2.17-alpine

# 6. Iniciar aplicação (Rails + Sidekiq)
foreman start -f Procfile.dev

# 7. Testar instalação
bin/test-simulation check
bin/test-simulation both (executa tanto sync quanto async)
bin/test-simulation sync
bin/test-simulation async
```

**Guia completo**: Ver [SETUP.md](SETUP.md)

---

## 🏗️ Arquitetura

### **Stack Tecnológica**

| Tecnologia | Versão | Propósito |
|------------|--------|-----------|
| Ruby | 3.4.5 | Linguagem base |
| Rails | 8.0.3 | Framework web |
| PostgreSQL | 14+ | Banco de dados principal |
| Redis | 6.2.17+ | Cache e filas (Sidekiq) |
| Sidekiq | 7.3.9 | Background jobs e webhooks |
| Puma | 7.1.0 | Application server |

### **Padrões Arquiteturais**

- **Hexagonal (Ports & Adapters)** - Desacoplamento entre domínio e infraestrutura
- **DDD-lite** - Aggregates simples, bounded contexts bem definidos
- **Event-driven** - Webhooks processados via background jobs
- **Result Monad** - Tratamento funcional de sucesso/erro
- **RFC 7807** - Error handling padronizado

---

## 📦 Requisitos

### **Sistema**

- Ruby 3.4.5 ou superior
- Rails 8.0.3
- PostgreSQL 14+
- Redis 6.2.17+
- Bundler 2.7+

### **Instalação**

#### PostgreSQL

```bash
# Ubuntu/Debian
sudo apt install postgresql postgresql-contrib

# macOS
brew install postgresql
```

#### Redis 6.2.17

```bash
# Via Docker (recomendado)
docker run -d -p 6379:6379 redis:6.2.17-alpine

# Via APT
sudo apt install redis-server

# Verificar
redis-cli ping  # Deve retornar: PONG
```

---

## 🎮 Uso

### **Arquivo Insomnia**

O arquivo [`Insomnia_Challenge_Payment_Gateway_API.json`](/docs/Insomnia_import.yaml) contém exemplos completos de requisições para todos os endpoints da API. Importe-o no Insomnia para facilitar os testes.

### **Headers Obrigatórios**

```bash
Accept-Language: pt-BR    # ou en-US
X-Tenant-Id: 1            # ID do tenant
X-Product-Code: PMS       # Código do produto (PMS|RES|CHN)
```

---

## 🧪 Simulações

### **Script de Simulação**

```bash
# Verificar pré-requisitos (servidor, Redis, Sidekiq)
bin/test-simulation check

# Testar modo SYNC (rápido, não precisa Sidekiq)
bin/test-simulation sync

# Testar modo ASYNC (realista, precisa Sidekiq)
bin/test-simulation async

# Testar ambos os modos
bin/test-simulation both

# Ver ajuda completa
bin/test-simulation --help
```

---

## 🧩 Features Implementadas

### ✅ Fase 01: Base Structure

- Models e migrations multi-gateway
- Concerns (Tenantable, MetadataStorage, GatewaySyncable, Statusable)
- Custom validators
- Seeds idempotentes

### ✅ Fase 02: API Endpoints

- 6 controllers (Customers, PaymentMethods, Plans, Charges, Subscriptions, Invoices)
- RFC 7807 error handling
- Idempotency via Redis
- Paginação cursor-based
- Internacionalização (pt-BR, en)

### ✅ Fase 03: Gateway Simulation

- Modo SYNC (finalização imediata)
- Modo ASYNC (webhook simulation 2-5s delay)
- WebhookSimulator + SimulateWebhookJob
- Script de teste automatizado

### ✅ Fase 04: Background Jobs

- Sidekiq 7.3.9 (Redis 6.2.17 compatible)
- Web UI (`/sidekiq`)
- Filas priorizadas
- Retry automático

---

## 🛠️ Troubleshooting

### Servidor não inicia

```bash
lsof -i :3000  # Verificar porta em uso
kill -9 <PID>  # Matar processo se necessário
```

### Redis não conecta

```bash
redis-cli ping  # Testar conexão
# Ou via Docker:
docker ps | grep redis
docker logs redis-billing
```

### Sidekiq não processa jobs

```bash
ps aux | grep sidekiq         # Verificar processo
tail -f log/sidekiq.log       # Ver logs
open http://localhost:3000/sidekiq  # Web UI
```

---

## 📊 Status do Projeto

**Cobertura do Desafio**: ~92.0%

| Categoria | Status |
|-----------|--------|
| API REST Endpoints | ✅ 100% |
| Models & Schema | ✅ 100% |
| Services | ✅ 100% |
| Gateway Simulation | ✅ 100% |
| Background Jobs | ✅ 100% |
| Adapter Real | ⚠️ 50% (Port pronto, adapter futuro) |

---

## Desafios do Projeto

- [1. Desenhe e explique como estruturaria a API (REST ou GraphQL)](./docs/API_STRUCTURE.md)
- [2. Modele os principais domínios (pagamento, cliente, produto, status, tipo de cobrança etc.)](./docs/DOMAIN_MODELING.md)
- [3. Explique como migraria clientes ASAAS → Pagar.me sem perda de controle](./docs/ASAAS_MIGRATION.md)
- [4. Sugira caminhos para escalar a solução e facilitar integração futura com o PMS real](./docs/SCALABILITY_AND_INTEGRATION.md)
- [5. Como lidaria com múltiplos produtos numa mesma fatura](./docs/CONSOLIDATED_INVOICES.md)
- [6. Como versionaria e estruturaria rotas da API pensando em futuro acoplamento com outros gateways](./docs/API_VERSIONING_MULTI_GATEWAY.md)
- [7. Como deixaria isso pronto para ser um produto independente](./docs/STANDALONE_PRODUCT.md)


## 🔗 Recursos Úteis

- [Ruby on Rails Guides](https://guides.rubyonrails.org/)
- [Sidekiq Documentation](https://github.com/sidekiq/sidekiq/wiki)
- [Redis Documentation](https://redis.io/docs/)
- [Pagar.me API](https://docs.pagar.me/)
- [RFC 7807 - Problem Details](https://tools.ietf.org/html/rfc7807)

---

## 📝 Licença

Projeto de desafio técnico.

Desenvolvedor: **Cláudio Santos**

Email: **claudio@sistnet.com.br**

---

**Última atualização**: 2025-10-30
