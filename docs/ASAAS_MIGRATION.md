# Migração ASAAS → Pagar.me

> **Nota**: Este documento descreve uma migração estratégica do ASAAS para Pagar.me.
> Embora ASAAS não esteja implementado no projeto atual, a arquitetura multi-gateway
> desenvolvida suporta esta migração sem refatorações significativas.

## 📋 Índice

- [1. Visão Geral](#1-visão-geral)
- [2. Análise de Riscos](#2-análise-de-riscos)
- [3. Estratégia de Migração](#3-estratégia-de-migração)
- [4. Fases Detalhadas](#4-fases-detalhadas)

---

## 1. Visão Geral

### 1.1 Objetivo

Migrar todos os clientes, assinaturas e histórico de pagamentos do **ASAAS** para **Pagar.me** de forma controlada, sem perda de dados, garantindo continuidade de serviço e zero downtime para os produtos (PMS, Motor de Reservas, Channel).

### 1.2 Premissas

- ✅ Gateway principal futuro: **Pagar.me**
- ✅ ASAAS permanece em modo **read-only** durante transição
- ✅ Dual-write desabilitado (apenas leitura ASAAS)
- ✅ Arquitetura multi-gateway já implementada
- ✅ Zero perda de histórico de transações
- ✅ Zero downtime para clientes finais

### 1.3 Escopo

**Migrar do ASAAS:**
- ✅ Clientes (customers)
- ✅ Métodos de pagamento (payment methods)
- ✅ Assinaturas ativas (subscriptions)
- ✅ Histórico de faturas (invoices)
- ✅ Histórico de transações (transactions)
- ✅ Planos de assinatura (plans)

**NÃO migrar:**
- ❌ Webhooks antigos (recriar no Pagar.me)
- ❌ Tokens de cartão (revalidação necessária)
- ❌ Logs internos do ASAAS
- ❌ Configurações específicas ASAAS

---

## 2. Análise de Riscos

### 2.1 Riscos Identificados

| Risco                                       | Impacto | Probabilidade | Mitigação                                   |
| ------------------------------------------- | ------- | ------------- | ------------------------------------------- |
| **R1**: Perda de dados durante migração     | CRÍTICO | BAIXA         | Backup completo + validação pós-migração    |
| **R2**: Downtime de produção                | ALTO    | MÉDIA         | Blue-green deployment + rollback plan       |
| **R3**: Falha na tokenização de cartões     | ALTO    | ALTA          | Recoleção controlada + fluxo de atualização |
| **R4**: Desalinhamento de datas de cobrança | MÉDIO   | MÉDIA         | Sincronização de `current_period_start/end` |
| **R5**: Inconsistência de status            | MÉDIO   | BAIXA         | Mapeamento de status ASAAS → Pagar.me       |
| **R6**: Webhooks duplicados                 | BAIXO   | MÉDIA         | Idempotência rigorosa (24h TTL)             |
| **R7**: Divergência de valores (taxas)      | ALTO    | BAIXA         | Reconciliação diária + alertas              |

### 2.2 Plano de Contingência

**Se R1/R2 ocorrer:**
1. Ativar rollback imediato (< 5 min)
2. Redirecionar tráfego para ASAAS
3. Restaurar backup
4. Investigar causa raiz

**Se R3 ocorrer:**
1. Enviar notificação para clientes afetados
2. Redirecionar para fluxo de atualização de cartão
3. Período de graça de 7 dias

---

## 3. Estratégia de Migração

### 3.1 Abordagem: **Strangler Fig Pattern**

Substituir gradualmente o ASAAS pelo Pagar.me, mantendo ambos operacionais durante transição.

```
┌─────────────────────────────────────────────────────────────┐
│                    FASE 1: INVENTÁRIO                       │
│  ┌──────────┐           ┌──────────┐                        │
│  │  ASAAS   │◄─────────►│ Billing  │                        │
│  │ (READ)   │  Extract  │   API    │                        │
│  └──────────┘           └──────────┘                        │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                  FASE 2: DUAL-READ                          │
│  ┌──────────┐           ┌──────────┐           ┌─────────┐  │
│  │  ASAAS   │◄─────────►│ Billing  │◄─────────►│ Pagar.me│  │
│  │ (READ)   │           │   API    │  (WRITE)  │  (NEW)  │  │
│  └──────────┘           └──────────┘           └─────────┘  │
│                              │                              │
│                              ▼                              │
│                         [BACKFILL]                          │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                  FASE 3: TRANSIÇÃO                          │
│  ┌──────────┐           ┌──────────┐           ┌─────────┐  │
│  │  ASAAS   │           │ Billing  │◄─────────►│ Pagar.me│  │
│  │(STANDBY) │           │   API    │  (PRIMARY)│ (ACTIVE)│  │
│  └──────────┘           └──────────┘           └─────────┘  │
│                              │                              │
│                              ▼                              │
│                      [VALIDATION 7d]                        │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                  FASE 4: CUT-OVER                           │
│                         ┌──────────┐           ┌─────────┐  │
│                         │ Billing  │◄─────────►│ Pagar.me│  │
│                         │   API    │  (ONLY)   │  (ONLY) │  │
│                         └──────────┘           └─────────┘  │
│  ┌──────────┐                                               │
│  │  ASAAS   │  [ARCHIVED]                                   │
│  └──────────┘                                               │
└─────────────────────────────────────────────────────────────┘
```

### 3.2 Princípios de Migração

1. **Incremental**: Migrar em lotes pequenos (10-20 clientes por vez)
2. **Validável**: Cada lote validado antes do próximo
3. **Reversível**: Rollback possível em qualquer fase
4. **Transparente**: Clientes não percebem mudança
5. **Auditável**: Log completo de todas operações

---

## 4. Fases Detalhadas

### 4.1 FASE 1: INVENTÁRIO E PREPARAÇÃO

#### Objetivos
- Inventariar todos os dados no ASAAS
- Congelar novas criações no ASAAS
- Preparar infraestrutura Pagar.me

#### Ações

- Extração de Dados ASAAS

- Análise de Inventário

- Congelar Novas Criações no ASAAS

- Preparar Sandbox Pagar.me


#### Entregas da Fase 1

- ✅ Relatório de inventário (CSV/JSON)
- ✅ Backup completo ASAAS (S3/GCS)
- ✅ ASAAS em modo read-only
- ✅ Sandbox Pagar.me configurado
- ✅ Plano de migração aprovado

---

### 4.2 FASE 2: BACKFILL E DUAL-READ (Semana 3-4)

#### Objetivos
- Migrar clientes e métodos de pagamento
- Recriar assinaturas no Pagar.me (sem cobrar)
- Validar dados migrados

#### Ações

- Migração de Customers

- Migração de Payment Methods (Recoleção)

⚠️ **CRÍTICO**: Tokens de cartão do ASAAS **não podem ser transferidos** para Pagar.me por questões de PCI-DSS (Proteção de Dados Sensíveis).

**Estratégia: Recoleção Controlada**

1. Identificação de Clientes: Listar todos os clientes com métodos de pagamento no ASAAS.
2. Geração de Tokens: Para cada cliente, gerar um token seguro para atualização do método de pagamento.
3. Envio de Emails: Disparar emails para os clientes com o link de atualização, utilizando o token gerado.
4. Monitoramento: Acompanhar a taxa de atualização e re-enviar lembretes conforme necessário.

**Template de Email**

```html
<!-- app/views/payment_method_recollection_mailer/request.html.erb -->
<h2>Atualização de Dados de Pagamento</h2>

<p>Olá <%= @customer.name %>,</p>

<p>
  Estamos migrando nosso sistema de pagamentos para oferecer uma experiência
  ainda melhor. Para continuar aproveitando nossos serviços sem interrupções,
  precisamos que você atualize seus dados de pagamento.
</p>

<p>
  <a href="<%= @update_url %>" style="background: #007bff; color: white; padding: 12px 24px; text-decoration: none; border-radius: 4px;">
    Atualizar Método de Pagamento
  </a>
</p>

<p>
  <strong>Este link expira em 24 horas</strong> (<%= l(@expires_at, format: :long) %>).
</p>

<p>
  Caso não consiga atualizar, sua próxima cobrança será suspensa e enviaremos
  um novo lembrete.
</p>
```

- Migração de Subscriptions (Sem Cobrar)

- Validação Pós-Migração

#### Entregas da Fase 2

- ✅ Customers migrados (100%)
- ✅ Payment methods solicitados (email enviado)
- ✅ Subscriptions criadas no Pagar.me (sem cobrar)
- ✅ Relatório de validação sem erros
- ✅ Logs de migração completos

---

### 4.3 FASE 3: TRANSIÇÃO E VALIDAÇÃO (Semana 5-6)

#### Objetivos
- Ativar cobranças no Pagar.me
- Monitorar webhooks e reconciliação
- ASAAS em standby (rollback ready)

#### Ações

- Feature Flag de Ativação

- Monitoramento de Webhooks

- Reconciliação Diária

- Período de Validação

Durante um período de dias, executar diariamente scripts de validação e monitoramento métrico.

#### Entregas da Fase 3

- ✅ Feature flag `pagarme_billing_active=true` ativada
- ✅ Webhooks Pagar.me funcionando (100% taxa sucesso)
- ✅ Reconciliação diária sem divergências
- ✅ Zero incidentes críticos durante uma semana
- ✅ ASAAS em standby (pronto para rollback)

---

### 4.4 FASE 4: CUT-OVER E DESATIVAÇÃO ASAAS

#### Objetivos
- Desativar completamente ASAAS
- Arquivar dados históricos
- Documentar lições aprendidas

#### Ações

- Desativação do ASAAS

- Limpeza de Código



**Última atualização**: 2025-01-30

```markdown
