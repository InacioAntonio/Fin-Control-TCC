# Spec: Consistência dos totais de Despesas

> **Status:** Implementada
> **Autor:** Inácio Antônio
> **Data:** 2026-11-11
> **Feature/Módulo:** `despesas` (+ `dashboard`, `financeiro_dashboard` no domínio)
> **Branch:** `teste-fases-1`
> **ADRs relacionados:** ADR-0005
> **Regras:** [`docs/RULES.md`](../RULES.md) — R1, R3, R7, R8
> **Design de referência:** Stitch › *Doctor Shift Dashboard* › "Gestão de Despesas"
> **Origem:** varredura de telas após a [spec de plantões](2026-11-11-consistencia-totais-plantoes.md)

---

## 1. Contexto e Problema

| ID | Bug | Onde | Regra |
| :-- | :-- | :-- | :-- |
| DSP-01 | Com uma categoria selecionada ou uma busca ativa, a lista mostra só as despesas filtradas, mas o card "Total do Mês" continua mostrando o total do mês inteiro, sem avisar. O usuário filtra "Transporte" e lê o total geral como se fosse de Transporte | `despesas_page.dart`, `despesa_summary_card.dart` | R7 |
| DSP-02 | O card diz "Total do Mês" sem dizer qual mês, embora o seletor fique logo acima | `despesa_summary_card.dart` | R1 |
| DSP-03 | Moeda montada na mão (`toStringAsFixed(2).replaceAll('.', ',')`), sem separador de milhar: aparece `R$ 1383,96` em Despesas e `R$ 1.383,96` no resto do app | `despesa_summary_card.dart:94,153`, `despesa_expense_card.dart:137` | R8 |
| DSP-04 | O total e a "maior categoria" eram calculados em dois lugares diferentes: `DespesasMesState.fromDespesas` (camada de apresentação) e `ObterResumoFinanceiroUseCase` (Home). `ResultadoMensal` fazia um terceiro `fold` | `despesas_providers.dart:146`, `obter_resumo_financeiro_usecase.dart`, `resultado_mensal.dart` | R3 |

## 2. Objetivos

- [x] Uma única função de domínio para total, quantidade e maior categoria das despesas.
- [x] O card diz o mês e, com filtro ativo, mostra também o total filtrado.
- [x] Moeda com separador de milhar em toda a tela.

### Fora de Escopo

- O estado de erro de Despesas ainda troca a tela inteira, inclusive o seletor de mês. Fica para uma spec de estados de erro.

## 3. Requisitos Funcionais

| ID | Descrição | Prioridade |
| :-- | :-- | :-- |
| RF-01 | `TotaisDespesas.calcular(Iterable<Despesa>)` em `despesas/domain/entities/` retorna `total`, `quantidade`, `categoriaMaiorGasto` e `valorMaiorGasto` | Must |
| RF-02 | `DespesasMesState`, `ObterResumoFinanceiroUseCase` e `ResultadoMensal` usam só `TotaisDespesas` | Must |
| RF-03 | O título do card vira **"Total de <mês>"** | Must |
| RF-04 | Com categoria ou busca ativa, o card mostra a linha **"Filtro atual: R$ X em N despesas"** abaixo do total do mês | Must |
| RF-05 | Valores com `NumberFormat` pt_BR (`R$ 1.383,96`) | Must |

## 4. Regras de Negócio

| ID | Regra |
| :-- | :-- |
| RN-01 | "Total de <mês>" = Σ `valor` de **todas** as despesas do mês, sem considerar os filtros |
| RN-02 | "Filtro atual" = Σ `valor` das despesas visíveis na lista |
| RN-03 | A maior categoria vem sempre do mês inteiro, não do filtro |

## 5. Arquitetura

| Camada | Mudança |
| :-- | :-- |
| Domain | Nova `TotaisDespesas`; `ResultadoMensal.totalDespesas` e o "maior gasto" da Home passam a usá-la |
| Presentation | `DespesasMesState` ganha `totaisFiltrados` e `filtroAtivo`; `DespesaSummaryCard` (widget puro) ganha `mes`, `filtroAtivo`, `totalFiltrado` e `quantidadeFiltrada` |

## 6. Critérios de Aceite

```gherkin
Cenário: Filtro por categoria não engana o total
  Dado despesas de R$ 380,00 em novembro, R$ 120,00 delas em Transporte
  Quando seleciono a categoria "Transporte"
  Então o card mostra "Total de novembro" R$ 500,00
  E mostra "Filtro atual: R$ 120,00 em 2 despesas"

Cenário: Separador de milhar
  Dado um total de 1383.96
  Então o card mostra "R$ 1.383,96"
```

## 7. Testes

- [x] `test/features/despesas/domain/entities/totais_despesas_test.dart`
- [x] `test/features/despesas/presentation/widgets/despesa_summary_card_test.dart` (título com o mês, milhar, linha do filtro)
- [x] `despesas_page_test.dart` ajustado ao formato pt_BR (espaço não separável depois de "R$")

## 8. Histórico

| Data | Autor | Alteração |
| :-- | :-- | :-- |
| 2026-11-11 | Inácio Antônio | Criação e implementação |
