# Spec: Histórico de recebimentos e glosas (reconhecida × contestada)

> **Status:** Implementada e testada no emulador (aguardando validação final do autor)
> **Autor:** Inácio Antônio
> **Data:** 2026-11-11
> **Feature/Módulo:** `plantoes` (+ `dashboard`, `financeiro_dashboard`, `relatorios`)
> **Branch:** `feat/historico-recebimentos` (a partir de `teste-fases-1`)
> **Plan relacionado:** `docs/plans/2026-11-11-historico-recebimentos-e-glosas.md`
> **ADRs relacionados:** ADR-0005 (saldo por competência); ADR-0006 (novo): o recebido vem dos lançamentos, com agregado mantido por gatilho
> **Série:** spec 2. Inclui a "data do pagamento".

---

## 1. Contexto e Problema

Hoje cada plantão guarda **um único** recebimento nas próprias colunas de `servico` (`valor_recebido_real`, `glosa`, `nota_fiscal`, `mes_competencia`, `motivo_contestacao`).

| ID | Problema | Onde |
| :-- | :-- | :-- |
| P-01 | Registrar de novo **sobrescreve**: R$ 500 e depois R$ 400 gravam R$ 400 | `ServicoRepositoryImpl.atualizarRecebimento` |
| P-02 | `data_pagamento` existe, mas nunca é gravada | `registrar_recebimento_page.dart` |
| P-03 | Toda glosa é tratada igual e deixa o plantão PAGO_PARCIAL, mesmo quando o médico concorda com o desconto | `CalcularStatusRecebimentoUseCase` |
| P-04 | Contestar é só um texto no plantão; o valor contestado não aparece como "a receber" | `ContestarDivergenciaUseCase` |
| P-05 | O saldo de pagamento parcial some: R$ 900 com R$ 500 pagos → os R$ 400 **não entram em "A receber"** | `Servico.aReceber`, `TotaisPlantoes` |
| P-06 | Valor e status são gravados pelo app; o total pode divergir do que foi lançado | `ConfirmarRecebimentoUseCase` |

## 2. Objetivos

- [ ] Cada pagamento é um **lançamento** com valor, data do pagamento, competência, nota fiscal, observações e glosa.
- [ ] O total recebido do plantão é **sempre** a soma dos lançamentos (RN-01).
- [ ] A glosa é **reconhecida** (perda aceita) ou **contestada** (continua devida).
- [ ] "A receber" inclui o saldo em aberto de qualquer plantão, inclusive os parciais.

### Fora de Escopo

- Conciliação mensal por hospital (`conciliacao_mensal`), anexos e importação de planilhas.
- Botões novos em Divergências: a contestação é resolvida **editando o lançamento** (RN-07).
- Aviso de pagamento acima do esperado.
- Converter `servico.mes_competencia` de `text` para `date`.

## 3. Histórias de Usuário

| ID | Como... | Quero... | Para... |
| :-- | :-- | :-- | :-- |
| US-01 | plantonista | registrar cada pagamento, mesmo em várias partes | saber quanto já entrou |
| US-02 | plantonista | ver os pagamentos de um plantão | conferir com meu extrato |
| US-03 | plantonista | dizer se concordo com uma glosa ou se vou contestar | não perder de vista o que me devem |
| US-04 | plantonista | corrigir ou excluir um pagamento lançado errado | manter os números certos |

## 4. Requisitos Funcionais

| ID | Descrição | Prioridade | História |
| :-- | :-- | :-- | :-- |
| RF-01 | Tabela `recebimento` (1 plantão → N lançamentos) | Must | US-01 |
| RF-02 | Campos do lançamento: `valor_recebido`, `data_pagamento`, `competencia`, `nota_fiscal`, `observacoes`, `valor_glosa`, `situacao_glosa`, `motivo_glosa` | Must | US-01, US-03 |
| RF-03 | Gatilho recalcula o agregado do plantão na mesma transação: `valor_recebido_real`, `glosa` (reconhecida), `glosa_contestada`, `data_pagamento` (a mais recente) e `status` (RN-04) | Must | — |
| RF-04 | O app **não** escreve agregado nem status de recebimento em `servico` | Must | — |
| RF-05 | A tela do plantão (rota atual de recebimento) mostra o resumo e a lista de lançamentos, com o mais recente primeiro | Must | US-02 |
| RF-06 | "+ Novo recebimento" abre o formulário com data do pagamento = hoje e competência = a do plantão, ambas editáveis | Must | US-01 |
| RF-07 | Editar e excluir lançamento; excluir pede confirmação (`showDeleteConfirmation`) | Must | US-04 |
| RF-08 | Glosa contestada exige motivo | Must | US-03 |
| RF-09 | "A receber" (Home e Histórico) = Σ saldo em aberto dos plantões não cancelados (RN-03) | Must | — |
| RF-10 | Recebido do mês (saldo, Financeiro, Relatórios, metas) = Σ dos lançamentos cuja competência é o mês (RN-06) | Must | — |
| RF-11 | Plantão cancelado não aceita lançamento | Must | — |
| RF-12 | Dados atuais viram 1 lançamento por plantão (RN-08) | Must | — |
| RF-13 | Em Divergências, "Contestar" passa a abrir a tela de recebimentos do plantão (sem fluxo novo) | Must | US-03 |

## 5. Requisitos Não Funcionais

- **Consistência:** só o gatilho escreve o agregado. Os casos C1–C9 rodam no domínio (Dart) e no banco (SQL), e os resultados têm que bater (seção 11).
- **Segurança (RLS):** o usuário só lê e grava lançamentos de **plantões dele**. A função do gatilho é `SECURITY INVOKER` com `set search_path = ''`.
- **Migration:** arquivo em `supabase/migrations/` (padrão do repositório, com comentário de data e objetivo), aplicado no banco via MCP depois de aprovado.
- **Localização:** `R$ 1.234,56`, `dd/MM/yyyy`, competência `mmm/aaaa`.

## 6. Regras de Negócio

Por plantão:

- **Esperado** = `valor_esperado` atual (bruto − retenção de imposto, ou bruto × (1 − desconto%)). ISS/IR/INSS **não são glosa**.
- **Recebido** = Σ `valor_recebido`.
- **Glosa reconhecida** = Σ `valor_glosa` com situação `RECONHECIDA`.
- **Glosa contestada** = Σ `valor_glosa` com situação `CONTESTADA`.
- **Saldo em aberto** = máx(0, Esperado − Recebido − Glosa reconhecida). O valor contestado **continua** no saldo em aberto.

| ID | Regra |
| :-- | :-- |
| RN-01 | O agregado do plantão é sempre derivado dos lançamentos; não existe escrita direta |
| RN-02 | Lançamento válido: `valor_recebido ≥ 0`, `valor_glosa ≥ 0` e ao menos um > 0; com `valor_glosa > 0`, a situação é obrigatória; com `CONTESTADA`, o motivo é obrigatório |
| RN-03 | "A receber" = Σ saldo em aberto dos plantões não cancelados |
| RN-04 | **Status**, nesta ordem: CANCELADO é preservado → sem lançamento: PENDENTE → glosa contestada > 0: DIVERGENTE → saldo em aberto ≤ R$ 0,01: PAGO → senão: PAGO_PARCIAL |
| RN-05 | ATRASADO continua temporal no app (PENDENTE há mais de 30 dias, `statusEfetivo`), como hoje |
| RN-06 | Recebido do mês = Σ `valor_recebido` dos lançamentos com `competencia` no mês. A competência do lançamento nasce igual à do plantão (`mesReferencia`) |
| RN-07 | Resolver contestação = editar o lançamento: mudar para `RECONHECIDA` (desistiu) ou zerar a glosa e lançar o pagamento recebido (hospital pagou) |
| RN-08 | **Migração:** plantão com `valor_recebido_real > 0` ou `glosa > 0` → 1 lançamento com valor, glosa (CONTESTADA se houver `motivo_contestacao`, senão RECONHECIDA), competência = `mes_competencia` ou o mês da `data`, NF, observação e `data_pagamento` copiadas |
| RN-09 | Plantão cancelado: sem lançamento novo; fica fora dos totais (como hoje) |

## 7. Modelo de Dados

### `public.recebimento` (nova)

| Coluna | Tipo | Regra |
| :-- | :-- | :-- |
| `id` | uuid PK | `gen_random_uuid()` |
| `servico_id` | uuid → `servico(id)` | `on delete cascade` |
| `usuario_id` | uuid → `auth.users(id)` | `default auth.uid()` |
| `valor_recebido` | numeric(12,2) | `≥ 0`, default 0 |
| `valor_glosa` | numeric(12,2) | `≥ 0`, default 0 |
| `situacao_glosa` | text | `RECONHECIDA` \| `CONTESTADA` \| null; obrigatória se `valor_glosa > 0` |
| `motivo_glosa` | text | obrigatório se `CONTESTADA` |
| `data_pagamento` | date | nula só em dados migrados |
| `competencia` | date | dia 1 do mês, obrigatória |
| `nota_fiscal`, `observacoes` | text | opcionais |
| `created_at`, `updated_at` | timestamptz | — |

CHECK `valor_recebido > 0 or valor_glosa > 0`. Índices `(servico_id)` e `(usuario_id, competencia)`.

### `servico`

- **Nova:** `glosa_contestada numeric default 0` (agregado).
- `valor_recebido_real`, `glosa` (= reconhecida), `data_pagamento` e `status` passam a ser escritos **só pelo gatilho**.
- `motivo_contestacao` e `contestado_em` ficam sem uso (o conteúdo migra para o lançamento).

### Gatilho

`after insert or update or delete on recebimento for each row` → `recalcular_recebimentos_servico(servico_id)`. O esperado é calculado dentro da função a partir das colunas atuais (`valor_bruto_previsto`, `retencao_total`, `percentual_desconto`), com a mesma fórmula de `Servico.valorEsperado`.

### RLS

- `select/update/delete`: `usuario_id = auth.uid()`.
- `insert`: `usuario_id = auth.uid()` **e** o plantão é do usuário.

## 8. Arquitetura (reaproveitando o que existe)

| Camada | Novo | Alterado / Removido |
| :-- | :-- | :-- |
| Data | `RecebimentoModel`, `RecebimentoRepositoryImpl` | `ServicoModel` lê `glosa_contestada`; sai `atualizarRecebimento` e `registrarContestacao` |
| Domain | `Recebimento`, `SituacaoGlosa`, `ResumoRecebimentos` (regra RN-04, pura), `IRecebimentoRepository`; UseCases `Registrar`, `Editar`, `Excluir` e `ObterRecebimentosDoMes` | `Servico.saldoAberto`; `TotaisPlantoes.aReceber`; `ResultadoMensal.totalRecebido`; saem `ConfirmarRecebimentoUseCase`, `ContestarDivergenciaUseCase` e `CalcularStatusRecebimentoUseCase` (substituídos por `ResumoRecebimentos`) |
| Presentation | `recebimentosDoPlantaoProvider` e notifiers de mutação; formulário de lançamento (casca + puro, ADR-0002) | `RegistrarRecebimentoPage` vira a tela de recebimentos (mesma rota, mesmos `RecebimentoInfoCard`/`RecebimentoFeedbackCard`); "Contestar" em Divergências abre essa tela; sai `RegistrarRecebimentoSheet` (código morto) |

Toda mutação chama `notificarMutacaoFinanceiraRef` e invalida `recebimentosDoPlantaoProvider(servicoId)`.

## 9. UI / UX

```
Recebimentos — UTI · 09/11/2026
┌────────────────────────────────────┐
│ Esperado           R$ 900,00       │
│ Recebido           R$ 800,00       │
│ Glosa reconhecida  R$   0,00       │
│ Glosa contestada   R$ 100,00       │
│ Em aberto          R$ 100,00       │
│ [ DIVERGENTE ]                     │
└────────────────────────────────────┘
PAGAMENTOS
┌────────────────────────────────────┐
│ 05/11/2026 · comp. nov/2026        │
│ R$ 800,00 · NF 1234                │
│ Glosa R$ 100,00 · Contestada       │
│ "Hora extra não paga"     ✎  🗑    │
└────────────────────────────────────┘
          [ + Novo recebimento ]
```

| Estado | Comportamento esperado |
| :-- | :-- |
| Loading | Indicador; app bar visível |
| Data | Resumo + lista |
| Empty | Resumo (R$ 0,00) e "+ Novo recebimento" visíveis; `ClinicalEmptyState` só no lugar da lista |
| Error | Mensagem + "Tentar novamente" |

## 10. Critérios de Aceite

**Casos da RN-04** (contrato do domínio **e** do gatilho):

| # | Esperado | Lançamentos | Recebido | Glosa rec. | Glosa cont. | Em aberto | Status |
| :-- | --: | :-- | --: | --: | --: | --: | :-- |
| C1 | 900 | — | 0 | 0 | 0 | 900 | PENDENTE |
| C2 | 900 | 900 | 900 | 0 | 0 | 0 | PAGO |
| C3 | 900 | 500 | 500 | 0 | 0 | 400 | PAGO_PARCIAL |
| C4 | 900 | 500 + 400 | 900 | 0 | 0 | 0 | PAGO |
| C5 | 900 | 800 + glosa 100 reconhecida | 800 | 100 | 0 | 0 | PAGO |
| C6 | 900 | 800 + glosa 100 contestada | 800 | 0 | 100 | 100 | DIVERGENTE |
| C7 | 900 | C6 com a glosa zerada + novo 100 | 900 | 0 | 0 | 0 | PAGO |
| C8 | 900 | 950 | 950 | 0 | 0 | 0 | PAGO |
| C9 | 900 (cancelado) | qualquer | — | — | — | — | CANCELADO |

```gherkin
Cenário: Pagamento em duas partes soma
  Dado um plantão de R$ 900,00 sem pagamentos
  Quando registro R$ 500,00 e depois R$ 400,00
  Então vejo 2 pagamentos, recebido R$ 900,00 e status PAGO

Cenário: Parcial aparece em "A receber"
  Dado um plantão de R$ 900,00 com R$ 500,00 pagos
  Então "A receber" na Home e no Histórico inclui R$ 400,00

Cenário: Glosa contestada continua devida
  Dado um pagamento de R$ 800,00 com glosa de R$ 100,00 contestada
  Então o plantão fica DIVERGENTE e "A receber" inclui R$ 100,00

Cenário: Data do pagamento é gravada
  Quando registro um pagamento sem mudar a data
  Então o lançamento fica com a data de hoje

Cenário: Excluir corrige o total
  Dado pagamentos de R$ 500,00 e R$ 400,00
  Quando excluo o de R$ 400,00 e confirmo
  Então o recebido volta a R$ 500,00 e o status a PAGO_PARCIAL
```

## 11. Estratégia de Testes

Só onde cabe; sem teste para getter trivial.

**Unitários**
- [ ] `ResumoRecebimentos`: C1–C9.
- [ ] Validação RN-02 (campos zerados, glosa sem situação, contestada sem motivo).
- [ ] UseCases (mocktail): validação, cancelado bloqueado, chamada certa ao repositório.
- [ ] `TotaisPlantoes.aReceber` com parcial e contestada.
- [ ] `ResultadoMensal` com lançamentos de competências diferentes.

**Integração**
- [ ] **Banco (SQL, `BEGIN … ROLLBACK` via MCP):** C1–C9 no gatilho; RLS (usuário A não vê nem grava em plantão do B); migração (recebido de cada plantão igual ao de antes).
- [ ] **App (padrão de `sincronia_plantoes_home_test.dart`):** registrar lançamento → Home e Histórico refletem o novo "A receber" (UseCases e providers reais, repositórios mockados).

**Widget**
- [ ] Tela de recebimentos nos 4 estados.
- [ ] Formulário: contestada sem motivo → erro no campo.
- [ ] Excluir pede confirmação.

## 12. Riscos

| # | Risco | Mitigação |
| :-- | :-- | :-- |
| 1 | A fórmula do esperado existe em Dart e em SQL | Os casos C1–C9 rodam nos dois e têm que bater |
| 2 | A fonte do "recebido do mês" muda em Home, Financeiro, Relatórios e metas de uma vez | Testes de consistência (ADR-0005) antes e depois; conferência com os dados do banco de teste |
| 3 | `servico.mes_competencia` é `text` no banco (a migration de 17/10 usa `ADD COLUMN IF NOT EXISTS`, e a coluna já existia) | A migração lê com `left(mes_competencia, 10)::date`; o lançamento novo já usa `date` |
| 4 | A tela antiga escreve direto em `servico` | Banco e app mudam na mesma branch; nada é usado no emulador entre a migration e a troca da tela |

## 13. Histórico de Alterações

| Data | Autor | Alteração |
| :-- | :-- | :-- |
| 2026-11-11 | Inácio Antônio | Criação. Decisões: recebido por competência do lançamento; contestada continua a receber; reconhecida fecha como PAGO; agregado por gatilho |
| 2026-11-12 | Inácio Antônio | Implementada na branch `feat/historico-recebimentos`; migration aplicada no banco de teste; testada no emulador (pagamento em partes, glosa contestada, exclusão) |
| 2026-11-11 | Inácio Antônio | Escopo enxugado: sem situação "revertida", sem botões novos em Divergências, sem aviso de excedente, sem coluna gerada |
