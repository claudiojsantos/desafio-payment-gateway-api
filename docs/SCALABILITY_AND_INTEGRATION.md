# Escalabilidade e Integração com PMS Real

## 📋 Índice

- [1. Visão Geral](#1-visão-geral)
- [2. Cenário Atual vs. Cenário Real](#2-cenário-atual-vs-cenário-real)
- [3. Caminhos de Escalabilidade](#3-caminhos-de-escalabilidade)
- [4. Integração com PMS Real](#4-integração-com-pms-real)
- [5. Event-Driven Architecture](#5-event-driven-architecture)
- [6. Multi-Region e High Availability](#6-multi-region-e-high-availability)
- [7. Performance e Otimização](#7-performance-e-otimização)
- [8. Segurança e Compliance](#8-segurança-e-compliance)
- [9. Observabilidade em Escala](#9-observabilidade-em-escala)
- [10. Roadmap de Evolução](#10-roadmap-de-evolução)
- [11. Conclusão](#11-conclusão)

---

## 1. Visão Geral

### 1.1 Objetivo

Este documento apresenta **caminhos práticos** para escalar a Billing API de um protótipo para um sistema de produção robusto, preparado para integrar com sistemas PMS reais (Property Management Systems) e atender milhares de hotéis simultaneamente.

### 1.2 Premissas de Escala

**Cenário Atual (Protótipo):**
- 🏨 ~10 hotéis (tenants)
- 👥 ~1.000 clientes
- 💳 ~100 transações/dia
- 📊 ~500 assinaturas ativas
- 🌎 Single-region (BR)
- 🗄️ PostgreSQL single-instance
- 🔴 Redis single-instance
- 🖥️ Monolito Rails API

**Cenário Real (Produção):**
- 🏨 **10.000+ hotéis** (multi-tenant)
- 👥 **1.000.000+ clientes**
- 💳 **100.000+ transações/dia** (pico: 1.000 req/s)
- 📊 **500.000+ assinaturas** ativas
- 🌎 **Multi-region** (BR, US, EU)
- 🗄️ PostgreSQL **cluster** (read replicas + sharding)
- 🔴 Redis **cluster** (HA + persistence)
- 🖥️ **Microservices** (optional) ou Modular Monolith

### 1.3 Princípios de Escalabilidade

1. ✅ **Horizontal Scaling First** - Adicionar servidores antes de otimizar verticalmente
2. ✅ **Database Reads vs Writes** - Separar leitura (replicas) de escrita (primary)
3. ✅ **Async by Default** - Processos longos sempre em background jobs
4. ✅ **Cache Aggressively** - Redis para hot data, CDN para assets
5. ✅ **Degrade Gracefully** - Circuit breakers e fallbacks
6. ✅ **Monitor Everything** - Observabilidade desde o início

---

## 2. Cenário Atual vs. Cenário Real

### 2.1 Comparação de Arquitetura

```
┌─────────────────────────────────────────────────────────────────┐
│                     CENÁRIO ATUAL (MVP)                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────┐      ┌──────────────┐      ┌──────────┐           │
│  │  Client  │─────►│  Rails API   │─────►│ Postgres │           │
│  │ (PMS/Web)│      │  (Monolith)  │      │ (Single) │           │
│  └──────────┘      └──────┬───────┘      └──────────┘           │
│                           │                                     │
│                           ▼                                     │
│                    ┌─────────────┐                              │
│                    │    Redis    │                              │
│                    │  (Single)   │                              │
│                    └─────────────┘                              │
│                           │                                     │
│                           ▼                                     │
│                    ┌─────────────┐                              │
│                    │   Sidekiq   │                              │
│                    │  (Workers)  │                              │
│                    └─────────────┘                              │
│                           │                                     │
│                           ▼                                     │
│                    ┌─────────────┐                              │
│                    │  Pagar.me   │                              │
│                    │  (Gateway)  │                              │
│                    └─────────────┘                              │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                  CENÁRIO REAL (PRODUÇÃO)                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────┐                                                   │
│  │   CDN    │──► Static Assets (JS/CSS/Images)                  │
│  └──────────┘                                                   │
│                                                                 │
│  ┌──────────┐      ┌──────────────────────────┐                 │
│  │  Client  │─────►│    Load Balancer (ALB)   │                 │
│  │ (PMS/Web)│      │   + WAF + DDoS Shield    │                 │
│  └──────────┘      └──────────┬───────────────┘                 │
│                               │                                 │
│                ┌──────────────┼──────────────┐                  │
│                ▼              ▼              ▼                  │
│         ┌────────────┐ ┌────────────┐ ┌────────────┐            │
│         │ Rails API  │ │ Rails API  │ │ Rails API  │            │
│         │ Instance 1 │ │ Instance 2 │ │ Instance N │            │
│         └─────┬──────┘ └─────┬──────┘ └─────┬──────┘            │
│               │              │              │                   │
│               └──────────────┼──────────────┘                   │
│                              ▼                                  │
│                  ┌────────────────────────┐                     │
│                  │   Connection Pooler    │                     │
│                  │     (PgBouncer)        │                     │
│                  └────────┬───────────────┘                     │
│                           │                                     │
│              ┌────────────┼────────────┐                        │
│              ▼            ▼            ▼                        │
│     ┌──────────────┐ ┌──────────┐ ┌──────────┐                  │
│     │   Postgres   │ │ Postgres │ │ Postgres │                  │
│     │   Primary    │ │ Replica1 │ │ Replica2 │                  │
│     │   (Writes)   │ │ (Reads)  │ │ (Reads)  │                  │
│     └──────────────┘ └──────────┘ └──────────┘                  │
│                                                                 │
│              ┌─────────────────────────┐                        │
│              │   Redis Cluster (HA)    │                        │
│              │  ┌──────┐ ┌──────┐      │                        │
│              │  │Master│ │Slave │      │                        │
│              │  └──────┘ └──────┘      │                        │
│              └──────────┬──────────────┘                        │
│                         │                                       │
│                         ▼                                       │
│              ┌─────────────────────────┐                        │
│              │   Sidekiq Workers (HA)  │                        │
│              │  ┌──────┐ ┌──────┐      │                        │
│              │  │Worker│ │Worker│ ...  │                        │
│              │  └──────┘ └──────┘      │                        │
│              └──────────┬──────────────┘                        │
│                         │                                       │
│              ┌──────────┴──────────┐                            │
│              ▼                     ▼                            │
│       ┌─────────────┐       ┌─────────────┐                     │
│       │  Pagar.me   │       │   Stripe    │                     │
│       │  (Gateway)  │       │  (Gateway)  │                     │
│       └─────────────┘       └─────────────┘                     │
│                                                                 │
│              ┌─────────────────────────┐                        │
│              │  Event Bus (SNS/SQS)    │                        │
│              │  ┌──────┐ ┌──────┐      │                        │
│              │  │Topic1│ │Topic2│      │                        │
│              │  └──────┘ └──────┘      │                        │
│              └─────────────────────────┘                        │
│                         │                                       │
│                         ▼                                       │
│              ┌─────────────────────────┐                        │
│              │  External Services      │                        │
│              │  • PMS Systems          │                        │
│              │  • Email (SES)          │                        │
│              │  • SMS (SNS)            │                        │
│              │  • Analytics (Segment)  │                        │
│              └─────────────────────────┘                        │
└─────────────────────────────────────────────────────────────────┘
```

### 2.2 Diferenças Principais

| Aspecto | MVP (Atual) | Produção (Real) |
|---------|-------------|-----------------|
| **Load Balancing** | ❌ Não | ✅ ALB + Auto-scaling |
| **Database** | Single instance | Primary + 2-3 Read Replicas |
| **Connection Pooling** | ❌ Direct connections | ✅ PgBouncer (1000+ connections) |
| **Redis** | Single instance | Cluster (Master-Slave + Sentinel) |
| **Workers** | 1-2 processos | 10-50 processos (auto-scaling) |
| **Monitoring** | Basic logs | APM + Tracing + Alerting |
| **Security** | Basic TLS | WAF + DDoS Shield + Rate Limiting |
| **Backup** | Manual | Automated (PITR + snapshots) |
| **Disaster Recovery** | ❌ Não | RTO < 1h, RPO < 5min |

---

## 3. Caminhos de Escalabilidade

### 3.1 FASE 1: Otimização Inicial (0-1k tenants)

**Objetivo:** Preparar infraestrutura para escala sem reescrever código.

#### 3.1.1 Database Read Replicas

#### 3.1.2 Connection Pooling (PgBouncer)

- ✅ Suporta 1000+ conexões simultâneas
- ✅ Reduz overhead de conexão em 80%
- ✅ Read queries não impactam writes

#### 3.1.3 Query Optimization

#### 3.1.4 Caching Strategy

**Cache Layers:**

```
┌─────────────────────────────────────────────┐
│         L1: Memory Cache (Rails)            │
│         • Rails.cache.fetch                 │
│         • Expires: 5-15 min                 │
└──────────────────┬──────────────────────────┘
                   │
                   ▼
┌─────────────────────────────────────────────┐
│         L2: Redis Cache                     │
│         • Customer, Plans, PaymentMethods   │
│         • Expires: 1-24 hours               │
└──────────────────┬──────────────────────────┘
                   │
                   ▼
┌─────────────────────────────────────────────┐
│         L3: CDN Cache (CloudFront)          │
│         • Static assets, API responses      │
│         • Expires: 1 day - 1 week           │
└──────────────────┬──────────────────────────┘
                   │
                   ▼
┌─────────────────────────────────────────────┐
│         L4: Database (Source of Truth)      │
└─────────────────────────────────────────────┘
```

---

### 3.2 FASE 2: Horizontal Scaling (1k-10k tenants)

**Objetivo:** Escalar horizontalmente com múltiplas instâncias.

#### 3.2.1 Load Balancer Setup (AWS)

#### 3.2.2 Health Check Endpoint

#### 3.2.3 Session Management (Stateless)

---

### 3.3 FASE 3: Database Sharding (10k+ tenants)

**Objetivo:** Particionar dados por tenant para escalar além de 10k tenants.

#### 3.3.1 Sharding Strategy

**Horizontal Partitioning por Tenant:**

**Alternativa: Citus Extension (PostgreSQL)**

- ✅ Escala horizontal transparente
- ✅ Queries cross-shard automáticas
- ✅ Rebalanceamento automático de shards

---

### 3.4 FASE 4: Microservices (Opcional)

**Objetivo:** Separar domínios em serviços independentes (apenas se necessário).

```
┌─────────────────────────────────────────────────────────────────┐
│                    MODULAR MONOLITH (Atual)                     │
├─────────────────────────────────────────────────────────────────┤
│  ┌────────────────────────────────────────────────────┐         │
│  │              Rails Application                     │         │
│  │  ┌──────────────┐  ┌──────────────┐                │         │
│  │  │   Billing    │  │   Catalog    │                │         │
│  │  │   Domain     │  │   Domain     │                │         │
│  │  └──────────────┘  └──────────────┘                │         │
│  │  ┌──────────────┐  ┌──────────────┐                │         │
│  │  │   Gateway    │  │  Webhooks    │                │         │
│  │  │   Adapters   │  │   Workers    │                │         │
│  │  └──────────────┘  └──────────────┘                │         │
│  └────────────────────────────────────────────────────┘         │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                    MICROSERVICES (Opcional)                     │
├─────────────────────────────────────────────────────────────────┤
│  ┌───────────────┐   ┌───────────────┐   ┌──────────────┐       │
│  │   Billing     │   │   Payments    │   │   Catalog    │       │
│  │   Service     │   │   Service     │   │   Service    │       │
│  │ (Customers,   │   │ (Charges,     │   │  (Plans,     │       │
│  │  Methods)     │   │  Refunds)     │   │  Products)   │       │
│  └───────┬───────┘   └───────┬───────┘   └──────┬───────┘       │
│          │                   │                   │              │
│          └───────────────────┼───────────────────┘              │
│                              ▼                                  │
│                  ┌────────────────────────┐                     │
│                  │    Event Bus (SNS)     │                     │
│                  └────────────────────────┘                     │
│                              │                                  │
│          ┌───────────────────┼───────────────────┐              │
│          ▼                   ▼                   ▼              │
│  ┌───────────────┐   ┌───────────────┐   ┌──────────────┐       │
│  │  Webhook      │   │  Notification │   │  Analytics   │       │
│  │  Service      │   │  Service      │   │  Service     │       │
│  └───────────────┘   └───────────────┘   └──────────────┘       │
└─────────────────────────────────────────────────────────────────┘
```

**⚠️ Recomendação:** Começar com **Modular Monolith** e extrair microservices apenas quando:
1. Time > 30 pessoas
2. Deploy independente crítico
3. Requisitos de escala muito diferentes por domínio

---

## 4. Integração com PMS Real

### 4.1 Desafios de Integração

**PMS Típicos:**
- 🏨 **Oracle Opera** (REST API + SOAP)
- 🏨 **Mews** (REST API moderna)
- 🏨 **Protel** (REST API + webhooks)
- 🏨 **RoomRaccoon** (REST API)
- 🏨 **Cloudbeds** (REST API + GraphQL)

**Complexidades:**
- ❌ APIs heterogêneas (REST, SOAP, GraphQL)
- ❌ Autenticação variada (API Key, OAuth2, SAML)
- ❌ Rate limits diferentes (100-10.000 req/day)
- ❌ Webhooks com formatos distintos
- ❌ Dados não normalizados

### 4.2 Strategy Pattern para PMS Adapters

### 4.3 Normalização de Dados PMS

### 4.4 Webhooks Bidirecionais (PMS ↔ Billing API)

### 4.5 Rate Limiting para PMS

---

## 5. Event-Driven Architecture

### 5.1 Event Bus (SNS + SQS)

### 5.2 Subscribers (Consumidores de Eventos)

---

## 6. Multi-Region e High Availability

### 6.1 Arquitetura Multi-Region (AWS)

```
┌──────────────────────────────────────────────────────────────────┐
│                        Route 53 (DNS)                            │
│              Latency-based Routing + Health Checks               │
└────────────────────┬─────────────────────┬───────────────────────┘
                     │                     │
        ┌────────────▼─────────┐  ┌────────▼──────────┐
        │   us-east-1 (BR)     │  │   eu-west-1 (EU)  │
        │                      │  │                   │
        │  ┌────────────────┐  │  │  ┌──────────────┐ │
        │  │  ALB + WAF     │  │  │  │  ALB + WAF   │ │
        │  └───────┬────────┘  │  │  └──────┬───────┘ │
        │          │           │  │         │         │
        │  ┌───────▼────────┐  │  │  ┌──────▼───────┐ │
        │  │ API Instances  │  │  │  │ API Instances│ │
        │  │ (Auto-scaling) │  │  │  │(Auto-scaling)│ │
        │  └───────┬────────┘  │  │  └──────┬───────┘ │
        │          │           │  │         │         │
        │  ┌───────▼────────┐  │  │  ┌──────▼───────┐ │
        │  │ RDS Primary    │◄─┼──┼──► RDS Replica  │ │
        │  │ (Multi-AZ)     │  │  │  │ (Read-only)  │ │
        │  └────────────────┘  │  │  └──────────────┘ │
        │                      │  │                   │
        │  ┌────────────────┐  │  │  ┌──────────────┐ │
        │  │ ElastiCache    │◄─┼──┼──► ElastiCache  │ │
        │  │ Redis Cluster  │  │  │  │Redis Cluster │ │
        │  └────────────────┘  │  │  └──────────────┘ │
        └──────────────────────┘  └───────────────────┘
```

### 6.2 Disaster Recovery

**RTO (Recovery Time Objective):** < 1 hora
**RPO (Recovery Point Objective):** < 5 minutos

---

## 7. Performance e Otimização

### 7.1 Benchmarks e Targets

| Métrica | MVP (Atual) | Produção (Target) |
|---------|-------------|-------------------|
| **API Latency (p95)** | < 300ms | < 100ms |
| **Throughput** | 10 req/s | 1.000 req/s |
| **Webhook Processing** | < 5s | < 1s |
| **Database Queries** | 10-50ms | < 10ms |
| **Cache Hit Ratio** | N/A | > 80% |
| **Error Rate** | < 1% | < 0.1% |

### 7.2 Database Query Optimization

---

## 8. Segurança e Compliance

### 8.1 PCI-DSS em Escala

### 8.2 Secrets Management (AWS Secrets Manager)

---

## 9. Observabilidade em Escala

### 9.1 APM (Application Performance Monitoring)

### 9.2 Distributed Tracing

### 9.3 SLO/SLA Monitoring

---

## 10. Roadmap de Evolução

### 10.1 Timeline de Implementação

```
┌─────────────────────────────────────────────────────────────────┐
│                        Q1 (Atual)                               │
├─────────────────────────────────────────────────────────────────┤
│ ✅ MVP funcional (single-region, monolito)                      │
│ ✅ Pagar.me como gateway principal                              │
│ ✅ Multi-tenancy por linha                                      │
│ ✅ Idempotência básica                                          │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                      Q2 (Escala Inicial)                        │
├─────────────────────────────────────────────────────────────────┤
│ 🎯 Database read replicas                                       │
│ 🎯 PgBouncer connection pooling                                 │
│ 🎯 Redis cluster (HA)                                           │
│ 🎯 ALB + Auto-scaling (2-10 instances)                          │
│ 🎯 APM (Datadog/New Relic)                                      │
│ 🎯 Integração com 2-3 PMS (Opera, Mews)                         │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                   Q3 (Multi-Gateway)                            │
├─────────────────────────────────────────────────────────────────┤
│ 🎯 Adicionar Stripe adapter                                     │
│ 🎯 Adicionar Adyen adapter                                      │
│ 🎯 Gateway routing por país/moeda                               │
│ 🎯 Event-driven architecture (SNS/SQS)                          │
│ 🎯 Webhooks bidirecionais com PMS                               │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                   Q4 (Escala Global)                            │
├─────────────────────────────────────────────────────────────────┤
│ 🎯 Multi-region (us-east-1 + eu-west-1)                         │
│ 🎯 Database sharding (10k+ tenants)                             │
│ 🎯 CDN para assets (CloudFront)                                 │
│ 🎯 Advanced caching (L1/L2/L3)                                  │
│ 🎯 Disaster Recovery (RTO < 1h)                                 │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                          Empresa                                │
├─────────────────────────────────────────────────────────────────┤
│ 🎯 Microservices (optional)                                     │
│ 🎯 GraphQL API para integrações complexas                       │
│ 🎯 Machine Learning (fraude, churn prediction)                  │
│ 🎯 White-label para revendedores                                │
│ 🎯 Marketplace de integrações (Zapier-like)                     │
└─────────────────────────────────────────────────────────────────┘
```

### 10.2 Métricas de Sucesso por Fase

| Fase | Tenants | Transações/dia | Latência p95 | Uptime |
|------|---------|----------------|--------------|--------|
| **Q1 (MVP)** | 10 | 100 | < 300ms | 99% |
| **Q2 (Escala)** | 100 | 10.000 | < 150ms | 99.5% |
| **Q3 (Global)** | 1.000 | 50.000 | < 100ms | 99.9% |
| **Q4 (Empresa)** | 10.000 | 100.000+ | < 50ms | 99.95% |

---

## 11. Conclusão

### 11.1 Resumo dos Caminhos de Escalabilidade

1. ✅ **Database Scaling**: Read replicas + PgBouncer + Sharding
2. ✅ **Horizontal Scaling**: ALB + Auto-scaling + Stateless design
3. ✅ **Cache Strategy**: L1 (Memory) → L2 (Redis) → L3 (CDN)
4. ✅ **PMS Integration**: Strategy pattern + Normalização + Webhooks
5. ✅ **Event-Driven**: SNS/SQS para desacoplamento
6. ✅ **Multi-Region**: Route53 + DR plan
7. ✅ **Observability**: APM + Tracing + SLO monitoring

### 11.2 Prioridades de Implementação

**CURTO PRAZO (Q2):**
1. Database read replicas (maior impacto/esforço)
2. PgBouncer (baixo esforço, alto impacto)
3. Redis cluster HA (médio esforço, alta criticidade)

**MÉDIO PRAZO (Q3):**
1. PMS adapters (Opera, Mews)
2. Event-driven architecture
3. Multi-gateway (Stripe, Adyen)

**LONGO PRAZO (Q4):**
1. Multi-region
2. Database sharding
3. Microservices (apenas se necessário)

---

**Documento criado em:** 2025-10-30
**Versão:** 1.0
**Última atualização:** 2025-10-30
