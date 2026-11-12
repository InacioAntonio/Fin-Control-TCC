# Spec: Histórico de recebimentos e glosas (reconhecida × contestada)

> **Status:** Em revisão
> **Autor:** Inácio Antônio
> **Data:** 2026-11-11
> **Feature/Módulo:** `plantoes` (+ `dashboard`, `financeiro_dashboard`, `relatorios`)
> **Branch:** `feat/historico-recebimentos` (a partir de `teste-fases-1`)
> **Plan relacionado:** `docs/plans/2026-11-11-historico-recebimentos-e-glosas.md`
> **ADRs relacionados:** ADR-0005 (saldo por competência); **ADR-0006 (novo):** recebimentos como fonte do recebido, com agregado mantido por gatilho
> **Regras:** [`docs/RULES.md`](../RULES.md) — R2, R3, R5, R6
> **Série:** spec 2. Absorve a "data do pagamento" e o "histórico de recebimentos" planejados antes.

---

## 1. Contexto e Problema

Hoje cada plantão guarda **um único** recebimento, direto nas colunas de `servico` (`valor_recebido_real`, `glosa`, `nota_fiscal`, `mes_competencia`, `motivo_contestacao`). Isso causa:

| ID | Problema | Onde |
| :-- | :-- | :-- |
| P-01 | **Registrar de novo sobrescreve.** Pagamento em partes perde dinheiro: R$ 500 e depois R$ 400 gravam R$ 400 | `ServicoRepositoryImpl.atualizarRecebimento` |
| P-02 | **A data do pagamento nunca é gravada.** A coluna `data_pagamento` existe, mas o app não escreve nela | `registrar_recebimento_page.dart` |
| P-03 | **Toda glosa é tratada igual.** O campo "Glosa / Desconto Retido" deixa o plantão PAGO_PARCIAL para sempre, mesmo quando o médico concorda com o desconto | `CalcularStatusRecebimentoUseCase` |
| P-04 | **Contestar é só um texto.** `motivo_contestacao` não muda o valor de situação: o contestado não aparece como "a receber" nem tem como ser resolvido | `ContestarDivergenciaUseCase` |
| P-05 | **O saldo de pagamento parcial some.** Plantão de R$ 900 com R$ 500 recebidos fica PAGO_PARCIAL, e os R$ 400 restantes **não entram em "A receber"**, porque `aReceber` só olha PENDENTE, ATRASADO e DIVERGENTE | `Servico.aReceber`, `TotaisPlantoes` |
| P-06 | **O status é gravado pelo app numa escrita separada.** Se uma escrita falhar no meio, valor e status ficam inconsistentes | `ConfirmarRecebimentoUseCase` |
| P-07 | **Código morto:** `RegistrarRecebimentoSheet` não é usado em lugar nenhum e duplica a página | `registrar_recebimento_sheet.dart` |

## 2. Objetivos

- [ ] Cada pagamento vira um **lançamento** próprio, com valor, data do pagamento, competência, nota fiscal, observações e glosa.
- [ ] O total recebido do plantão é **sempre** a soma dos lançamentos, sem possibilidade de divergência (RN-01).
- [ ] A glosa tem situação: **reconhecida** (perda aceita), **contestada** (ainda devida) ou **revertida** (hospital pagou).
- [ ] O saldo em aberto de qualquer plantão, inclusive os parciais, aparece em "A receber".
- [ ] O médico vê o histórico de pagamentos de cada plantão.

### Fora de Escopo

- Conciliação mensal por hospital (tabela `conciliacao_mensal`, hoje vazia).
- Anexos (comprovante/demonstrativo em PDF).
- Converter `servico.mes_competencia` de `text` para `date` (registrado como dívida técnica; o lançamento novo já nasce com `date`).
- Importação de planilhas.

## 3. Histórias de Usuário

| ID | Como... | Quero... | Para... |
| :-- | :-- | :-- | :-- |
| US-01 | plantonista | registrar cada pagamento que o hospital faz, mesmo em várias partes | saber exatamente quanto já entrou |
| US-02 | plantonista | ver a lista de pagamentos de um plantão, com datas e notas | conferir com meu extrato |
| US-03 | plantonista | dizer se concordo com uma glosa ou se vou contestar | não perder de vista o que o hospital me deve |
| US-04 | plantonista | resolver uma contestação ("hospital pagou" ou "desisti") | fechar a conta do plantão |
| US-05 | plantonista | corrigir ou excluir um pagamento lançado errado | manter os números certos |

## 4. Requisitos Funcionais

| ID | Descrição | Prioridade | História |
| :-- | :-- | :-- | :-- |
| RF-01 | Nova tabela `recebimento` (1 plantão → N lançamentos) | Must | US-01 |
| RF-02 | Lançamento: `valor_recebido`, `data_pagamento`, `competencia`, `nota_fiscal`, `observacoes`, `valor_glosa`, `situacao_glosa`, `motivo_glosa` | Must | US-01, US-03 |
| RF-03 | Gatilho no banco recalcula, na mesma transação, o agregado do plantão: `valor_recebido_real`, `glosa` (reconhecida), `glosa_contestada`, `data_pagamento` (a mais recente) e `status` (RN-04) | Must | — |
| RF-04 | O app **nunca** escreve o agregado nem o status de recebimento em `servico` | Must | — |
| RF-05 | Tela do plantão mostra resumo (esperado, recebido, glosas, saldo em aberto) e a lista de lançamentos, com o mais recente primeiro | Must | US-02 |
| RF-06 | "+ Novo recebimento" abre o formulário com data do pagamento = hoje e competência = a do plantão, ambas editáveis | Must | US-01 |
| RF-07 | Editar e excluir lançamento; excluir pede confirmação (`showDeleteConfirmation`) | Must | US-05 |
| RF-08 | Glosa contestada exige motivo | Must | US-03 |
| RF-09 | Em Divergências, a glosa contestada tem duas ações: **"Hospital pagou"** (marca a glosa como revertida e abre um novo recebimento com o valor preenchido) e **"Aceitar glosa"** (muda para reconhecida) | Must | US-04 |
| RF-10 | "A receber" (Home e Histórico) = soma do **saldo em aberto** dos plantões não cancelados (RN-03) | Must | — |
| RF-11 | Recebido do mês (saldo, Financeiro, Relatórios, metas) = soma dos lançamentos cuja **competência** é o mês (RN-06) | Must | — |
| RF-12 | Plantão cancelado não aceita lançamento novo | Must | — |
| RF-13 | Recebido acima do esperado: o plantão fica PAGO e a tela mostra "recebido R$ X a mais" | Should | — |
| RF-14 | Remover `RegistrarRecebimentoSheet` (código morto) | Should | — |
| RF-15 | Os dados atuais viram um lançamento por plantão (migração, RN-08) | Must | — |

## 5. Requisitos Não Funcionais

- **Consistência:** o agregado é escrito **só** pelo gatilho; um teste de paridade compara o cálculo do domínio Dart com o do gatilho, caso a caso (seção 11).
- **Segurança (RLS):** `recebimento` com RLS; o usuário só lê e grava lançamentos de **plantões dele**. A função do gatilho é `SECURITY INVOKER` com `search_path` fixo (evita os alertas que o Supabase já aponta nas funções atuais).
- **Migração rastreada:** aplicada via `apply_migration` (hoje o banco não tem histórico de migrations) e salva em `supabase/migrations/`.
- **Localização:** moeda `R$ 1.234,56`, datas `dd/MM/yyyy`, competência `mmm/aaaa`.

## 6. Regras de Negócio

**Definições** (por plantão):

- **Esperado** = `valor_esperado` (bruto − retenções de imposto, ou bruto × (1 − desconto%)). ISS/IR/INSS **não são glosa**: já saem do esperado.
- **Recebido** = Σ `valor_recebido` dos lançamentos.
- **Glosa reconhecida** = Σ `valor_glosa` com situação `RECONHECIDA`.
- **Glosa contestada** = Σ `valor_glosa` com situação `CONTESTADA`.
- **Saldo em aberto** = máx(0, Esperado − Recebido − Glosa reconhecida). A glosa contestada **continua no saldo em aberto**.

| ID | Regra | Exemplo |
| :-- | :-- | :-- |
| RN-01 | O agregado do plantão é sempre derivado dos lançamentos; não existe escrita direta | Excluir um lançamento recalcula o plantão na hora |
| RN-02 | Lançamento válido: `valor_recebido ≥ 0`, `valor_glosa ≥ 0` e pelo menos um dos dois > 0; com `valor_glosa > 0`, a situação é obrigatória; com situação `CONTESTADA`, o motivo é obrigatório | Glosa de R$ 100 contestada sem motivo → erro no campo |
| RN-03 | "A receber" = Σ saldo em aberto dos plantões não cancelados | R$ 900 com R$ 500 pagos → R$ 400 a receber |
| RN-04 | **Status** (em ordem): CANCELADO é preservado → sem lançamento: PENDENTE → glosa contestada > 0: DIVERGENTE → saldo em aberto ≤ R$ 0,01: PAGO → senão: PAGO_PARCIAL | Tabela de casos na seção 10 |
| RN-05 | ATRASADO continua temporal no app (PENDENTE há mais de 30 dias), como hoje (`statusEfetivo`) | — |
| RN-06 | Recebido do mês = Σ `valor_recebido` dos lançamentos cuja `competencia` cai no mês. A competência do lançamento nasce igual à do plantão (`mesReferencia`) | Plantão de out/2026 pago em parcelas com competência out → conta em outubro |
| RN-07 | Situação **REVERTIDA**: a contestação foi ganha; a glosa deixa de contar, e o pagamento entra como novo lançamento | Contestou R$ 100 → hospital pagou → glosa revertida + lançamento de R$ 100 |
| RN-08 | **Migração:** cada plantão com `valor_recebido_real > 0` ou `glosa > 0` vira 1 lançamento: valor = `valor_recebido_real`, glosa = `glosa` (situação CONTESTADA se houver `motivo_contestacao`, senão RECONHECIDA), competência = `mes_competencia` ou o mês da `data`, NF e observação copiadas, `data_pagamento` = a do plantão (pode ser nula) | — |
| RN-09 | Plantão cancelado não aceita lançamento (RF-12); os lançamentos existentes continuam no histórico, mas o plantão segue fora dos totais | — |

## 7. Modelo de Dados

### Tabela nova `public.recebimento`

| Coluna | Tipo | Regra |
| :-- | :-- | :-- |
| `id` | uuid PK | `gen_random_uuid()` |
| `servico_id` | uuid FK → `servico(id)` | `on delete cascade` |
| `usuario_id` | uuid FK → `auth.users` | `default auth.uid()`; usado no RLS |
| `valor_recebido` | numeric(12,2) | `≥ 0`, default 0 |
| `data_pagamento` | date | nula só em dados migrados |
| `competencia` | date | dia 1 do mês; obrigatória |
| `valor_glosa` | numeric(12,2) | `≥ 0`, default 0 |
| `situacao_glosa` | text | `RECONHECIDA` \| `CONTESTADA` \| `REVERTIDA` \| null; obrigatória se `valor_glosa > 0` (CHECK) |
| `motivo_glosa` | text | obrigatório se `CONTESTADA` (CHECK) |
| `nota_fiscal`, `observacoes` | text | opcionais |
| `created_at`, `updated_at` | timestamptz | — |

CHECK: `valor_recebido > 0 or valor_glosa > 0`. Índice: `(servico_id)`, `(usuario_id, competencia)`.

### Alterações em `servico`

- `valor_esperado`: **coluna gerada** com a mesma fórmula do `Servico.valorEsperado`. O gatilho lê daqui, e o teste de paridade garante que Dart e SQL batem.
- `glosa_contestada` numeric default 0: agregado mantido pelo gatilho.
- `valor_recebido_real`, `glosa` (= reconhecida), `data_pagamento` e `status` passam a ser **escritos só pelo gatilho**.
- `motivo_contestacao` / `contestado_em`: o conteúdo migra para o lançamento; as colunas ficam sem uso (remoção numa migration futura).

### Gatilho

`after insert or update or delete on recebimento for each row` → `recalcular_recebimentos_servico(servico_id)`. Em update que muda o `servico_id`, recalcula os dois plantões. A função aplica RN-04 e não toca em plantão CANCELADO.

### RLS de `recebimento`

- `select / update / delete`: `usuario_id = auth.uid()`.
- `insert`: `usuario_id = auth.uid()` **e** o `servico_id` pertence ao usuário (`exists` em `servico`).

## 8. Arquitetura da Solução

| Camada | Artefatos |
| :-- | :-- |
| Data | `RecebimentoModel`; `IRecebimentoRepository` / `RecebimentoRepositoryImpl` (listar por plantão, listar por competência, criar, atualizar, excluir); `ServicoModel` lê `glosa_contestada` e `valor_esperado` |
| Domain | `Recebimento`, `SituacaoGlosa`; **`ResumoRecebimentos.calcular(esperado, lançamentos)`**, função pura com RN-04 (fonte para previews e testes de paridade); UseCases `RegistrarRecebimento`, `EditarRecebimento`, `ExcluirRecebimento`, `ResolverContestacao(ganha \| perdida)`, `ObterRecebimentosDoMes` |
| Domain (ajustes) | `Servico.saldoAberto`; `TotaisPlantoes.aReceber` = Σ saldo em aberto; `ResultadoMensal.totalRecebido` vindo dos lançamentos por competência; saem `ConfirmarRecebimentoUseCase`, `ContestarDivergenciaUseCase`, `IServicoRepository.atualizarRecebimento`/`registrarContestacao` e `CalcularStatusRecebimentoUseCase` (vira `ResumoRecebimentos`) |
| Presentation | `recebimentosDoPlantaoProvider` (family, `AsyncNotifier`); notifiers de mutação com `notificarMutacaoFinanceiraRef`; `RecebimentosPlantaoPage` (substitui `RegistrarRecebimentoPage`, mesma rota); `RecebimentoFormSheet` (casca Consumer + formulário puro, ADR-0002); Divergências com as ações da RF-09 |
| GetIt | Repositório e UseCases novos em `injection.dart`; nada de estado de UI (LEI 2) |

### Sincronia Reativa

Toda mutação de lançamento chama `notificarMutacaoFinanceiraRef` (plantões, divergências, Home, Financeiro, Relatórios) e invalida `recebimentosDoPlantaoProvider(servicoId)`.

## 9. UI / UX

Referências no Stitch (*Doctor Shift Dashboard*): "Controle de Divergências", "Padrão de Modal". Componentes reaproveitados: `ClinicalTextField`, `ConfirmationModal` (`delete` e `warning`), `ClinicalEmptyState`, `RecebimentoFeedbackCard`, `RecebimentoInfoCard`.

```
Recebimentos — UTI · 09/11/2026
┌────────────────────────────────────┐
│ Esperado           R$ 900,00       │
│ Recebido           R$ 500,00       │
│ Glosa reconhecida  R$   0,00       │
│ Glosa contestada   R$ 100,00  ⚠    │
│ Em aberto          R$ 400,00       │
│ [ DIVERGENTE ]                     │
└────────────────────────────────────┘
HISTÓRICO
┌────────────────────────────────────┐
│ 05/11/2026 · comp. nov/2026        │
│ R$ 500,00 · NF 1234                │
│ Glosa R$ 100,00 · Contestada       │
│ "Hora extra não paga"     ✎  🗑    │
└────────────────────────────────────┘
          [ + Novo recebimento ]
```

### Contrato dos 4 Estados (tela de recebimentos)

| Estado | Comportamento esperado |
| :-- | :-- |
| Loading | Indicador; a app bar continua visível |
| Data | Resumo + lista de lançamentos |
| Empty | Resumo (recebido R$ 0,00) e botão "+ Novo recebimento" visíveis; `ClinicalEmptyState` só no lugar da lista ("Nenhum pagamento registrado") |
| Error | Mensagem + "Tentar novamente" |

## 10. Critérios de Aceite

**Tabela de casos de RN-04** (é também a base do teste de paridade Dart × SQL):

| # | Esperado | Lançamentos | Recebido | Glosa rec. | Glosa cont. | Em aberto | Status |
| :-- | --: | :-- | --: | --: | --: | --: | :-- |
| C1 | 900 | — | 0 | 0 | 0 | 900 | PENDENTE |
| C2 | 900 | 900 | 900 | 0 | 0 | 0 | PAGO |
| C3 | 900 | 500 | 500 | 0 | 0 | 400 | PAGO_PARCIAL |
| C4 | 900 | 500 + 400 | 900 | 0 | 0 | 0 | PAGO |
| C5 | 900 | 800 + glosa 100 reconhecida | 800 | 100 | 0 | 0 | PAGO |
| C6 | 900 | 800 + glosa 100 contestada | 800 | 0 | 100 | 100 | DIVERGENTE |
| C7 | 900 | C6 + glosa revertida + 100 | 900 | 0 | 0 | 0 | PAGO |
| C8 | 900 | 950 | 950 | 0 | 0 | 0 | PAGO (+ "R$ 50,00 a mais") |
| C9 | 900 | só glosa 900 reconhecida | 0 | 900 | 0 | 0 | PAGO |
| C10 | 900 (cancelado) | qualquer | — | — | — | — | CANCELADO |

```gherkin
Cenário: Pagamento em duas partes soma, não sobrescreve
  Dado um plantão de R$ 900,00 sem pagamentos
  Quando registro R$ 500,00 em 05/11 e R$ 400,00 em 20/11
  Então o histórico mostra 2 pagamentos
  E o recebido é R$ 900,00 e o status é PAGO

Cenário: Parcial aparece em "A receber"
  Dado um plantão de R$ 900,00 com R$ 500,00 pagos
  Então "A receber" na Home e no Histórico inclui R$ 400,00

Cenário: Glosa contestada continua devida
  Dado um pagamento de R$ 800,00 com glosa de R$ 100,00 contestada ("hora extra não paga")
  Então o plantão fica DIVERGENTE
  E "A receber" inclui R$ 100,00

Cenário: Hospital pagou a contestação
  Dado a glosa contestada de R$ 100,00
  Quando toco em "Hospital pagou" e confirmo o recebimento de R$ 100,00
  Então a glosa fica revertida e o plantão fica PAGO

Cenário: Data do pagamento é gravada
  Quando registro um pagamento sem mudar a data
  Então o lançamento é gravado com a data de hoje
  E a data do pagamento do plantão é a do último lançamento

Cenário: Excluir corrige o total
  Dado um plantão com pagamentos de R$ 500,00 e R$ 400,00
  Quando excluo o de R$ 400,00 e confirmo
  Então o recebido volta a R$ 500,00 e o status a PAGO_PARCIAL
```

## 11. Estratégia de Testes

- [ ] **Domínio:** `ResumoRecebimentos.calcular` com a tabela C1–C10.
- [ ] **Paridade Dart × SQL:** os mesmos casos C1–C10 rodados no banco de teste dentro de `BEGIN … ROLLBACK` (via MCP), comparando `valor_recebido_real`, `glosa`, `glosa_contestada` e `status` com o domínio.
- [ ] **RLS:** usuário A não lê nem grava lançamento de plantão do usuário B (`as_level`/`set role` em transação com rollback).
- [ ] **Migração:** depois de aplicada, o recebido de cada plantão é igual ao de antes (consulta de conferência).
- [ ] **UseCases** (mocktail): validações da RN-02, cancelado bloqueado, resolução da contestação.
- [ ] **Totais:** `aReceber` com parcial (RN-03); invariante Home × Histórico (RULES R6).
- [ ] **Widget:** tela de recebimentos nos 4 estados; formulário (glosa contestada sem motivo → erro); Divergências ("Hospital pagou" e "Aceitar glosa").

## 12. Riscos e Questões em Aberto

| # | Risco / Pergunta | Mitigação / Responsável |
| :-- | :-- | :-- |
| 1 | A fórmula do esperado existe em Dart **e** em SQL (coluna gerada) | Teste de paridade; o app passa a ler `valor_esperado` do banco para totais |
| 2 | Mudar a fonte do "recebido do mês" (plantão → lançamentos) afeta Home, Financeiro, Relatórios e metas de uma vez | Fase própria no plano, com testes de consistência do ADR-0005 rodando antes e depois |
| 3 | O banco não tem histórico de migrations e há divergência entre repositório e banco (`mes_competencia` é `text` no banco e `timestamptz` na migration do repo) | A migration nova não assume o tipo: converte com `left(mes_competencia, 10)::date`; a dívida fica registrada |
| 4 | Recebimento a maior pode ser erro de digitação | RF-13 mostra o excedente; o formulário avisa (modal `warning`) quando o valor passa do saldo em aberto |
| 5 | O gatilho roda com os privilégios do usuário (`SECURITY INVOKER`) e precisa atualizar `servico` | A policy atual de `servico` (ALL para o dono) já permite |

## 13. Histórico de Alterações

| Data | Autor | Alteração |
| :-- | :-- | :-- |
| 2026-11-11 | Inácio Antônio | Criação. Decisões: recebido por competência do lançamento; glosa contestada continua a receber; reconhecida fecha como PAGO; agregado por gatilho no banco |
