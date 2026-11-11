# Spec: Relatórios e Financeiro: rótulos, saldo e estado vazio

> **Status:** Implementada
> **Autor:** Inácio Antônio
> **Data:** 2026-11-11
> **Feature/Módulo:** `relatorios`, `financeiro_dashboard`
> **Branch:** `teste-fases-1`
> **ADRs relacionados:** ADR-0005
> **Regras:** [`docs/RULES.md`](../RULES.md) — R1, R2, R3; `AGENTS.md` LEI 4
> **Origem:** varredura de telas após a [spec de plantões](2026-11-11-consistencia-totais-plantoes.md)

---

## 1. Contexto e Problema

| ID | Bug | Onde | Regra |
| :-- | :-- | :-- | :-- |
| REL-01 | Em um mês sem lançamentos, Relatórios **escondia os cards de resumo** (saldo, plantões, despesas) e mostrava só o `ClinicalEmptyState`. O próprio teste garantia esse comportamento, que é proibido pela LEI 4 | `relatorios_page.dart`, `relatorios_page_test.dart` | LEI 4 |
| REL-02 | Os cards diziam "Plantões" / "N registros" e "Saldo do Mês": os mesmos rótulos ambíguos que causaram o bug da Home | `relatorios/.../resumo_cards_section.dart` | R1 |
| REL-03 | O saldo era recalculado dentro do widget (`totalRecebido - total`) | `relatorios/.../resumo_cards_section.dart:25` | R3 |
| FIN-01 | O widget `SaldoMesSection` recalculava o saldo (`totalReceitas - totalDespesas`), embora `DashboardData.saldo` já existisse | `saldo_mes_section.dart:27` | R3 |
| FIN-02 | O Financeiro chamava de **"Receitas"** o que o resto do app chama de **"Recebido"** | `saldo_mes_section.dart:65` | R2 |

## 2. Objetivos

- [x] Relatórios mantém os cards visíveis (zerados) num mês vazio; o `ClinicalEmptyState` substitui só a tabela de detalhamento.
- [x] Rótulos iguais aos da Home: "Saldo de <mês>", "Previsto em <mês>", "Despesas em <mês>".
- [x] O saldo vem de uma única regra de domínio (`ResultadoMensal.saldoDe`).
- [x] "Recebido" como único termo para valor recebido.

### Fora de Escopo

- O Detalhamento de Relatórios lista só despesas. Incluir plantões é decisão de produto.

## 3. Requisitos Funcionais

| ID | Descrição | Prioridade |
| :-- | :-- | :-- |
| RF-01 | `RelatoriosPage` sempre renderiza `ResumoCardsSection`; com `isEmpty`, o `ClinicalEmptyState` aparece no lugar da `TabelaItensSection` | Must |
| RF-02 | `ResultadoMensal.saldoDe({recebido, despesas})` é a única implementação da regra; `ResultadoMensal.saldo`, `DashboardData.saldo` e `RelatoriosUiState.saldo` usam essa função | Must |
| RF-03 | `ResumoCardsSection` (Relatórios) e `SaldoMesSection` (Financeiro) recebem `saldo` pronto pelo construtor | Must |
| RF-04 | Cards de Relatórios: "Saldo de <mês>", "Previsto em <mês>" com `N plantões · R$ X recebidos`, "Despesas em <mês>" com `N despesas` | Must |
| RF-05 | No Financeiro, a linha "Receitas" vira "Recebido" | Should |

## 4. Critérios de Aceite

```gherkin
Cenário: Mês vazio em Relatórios
  Dado outubro/2026 sem plantões e sem despesas
  Quando abro Relatórios em outubro
  Então vejo "Saldo de outubro" R$ 0,00 e "0 plantões"
  E o ClinicalEmptyState aparece no lugar do detalhamento
  E o seletor de mês continua funcionando

Cenário: Mesmo rótulo da Home
  Dado novembro/2026 com 3 plantões
  Então Relatórios mostra "Previsto em novembro" com "3 plantões · R$ X recebidos"
```

## 5. Testes

- [x] `relatorios_page_test.dart`: o caso vazio agora exige `ResumoCardsSection` visível; o caso com dados verifica os novos rótulos.
- [x] Testes de `financeiro_dashboard` passam sem alteração.

## 6. Histórico

| Data | Autor | Alteração |
| :-- | :-- | :-- |
| 2026-11-11 | Inácio Antônio | Criação e implementação |
