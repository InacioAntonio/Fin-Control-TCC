# Spec: Consistência dos totais de plantões (Home × Histórico)

> **Status:** Implementada
> **Autor:** Inácio Antônio
> **Data:** 2026-11-11
> **Feature/Módulo:** `dashboard`, `plantoes`
> **Branch:** `fix/consistencia-totais-plantoes`
> **ADRs relacionados:** ADR-0005 (fonte única do saldo mensal)
> **Regras:** [`docs/RULES.md`](../RULES.md) — R1, R2, R3, R5
> **Design de referência:** Stitch › projeto *Doctor Shift Dashboard* › telas "Doctor Dashboard" e "Listagem de Locais e Serviços"

---

## 1. Contexto e Problema

O médico abre o app e vê dois valores de plantões que não batem:

| Tela | Rótulo | Valor | Fórmula real no código |
| :-- | :-- | :-- | :-- |
| Home › card "Plantões" | `Plantões` / `3 registros` | R$ 1.383,96 | `ResultadoMensal.totalPrevisto`: soma do `valorEsperado` dos plantões **do mês atual por competência**, **de qualquer status** (pago, parcial, pendente…) exceto cancelado |
| Histórico de Plantões › card azul | `Total a receber` | R$ 1.419,96 | soma do `valorEsperado` dos plantões **de todos os meses** com `aReceber` (pendente/atrasado/divergente), após a busca e o chip |

Os dois números estão "certos" para a própria fórmula, mas medem coisas diferentes (**período** diferente e **status** diferentes) e **nenhum rótulo diz isso**. Para o usuário, é bug: ele não sabe em qual número confiar.

Fontes:
- [obter_resumo_financeiro_usecase.dart:82](../../fin_control/lib/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart#L82)
- [plantoes_pendentes_page.dart:109-112](../../fin_control/lib/features/plantoes/presentation/pages/plantoes_pendentes_page.dart#L109-L112) (conta feita **dentro da Page**, fora do domínio)
- [resumo_cards_section.dart:150-170](../../fin_control/lib/features/dashboard/presentation/widgets/resumo_cards_section.dart#L150-L170)

### Bugs relacionados encontrados na mesma tela

| ID | Bug | Onde |
| :-- | :-- | :-- |
| BUG-01 | Card "Plantões" da Home não diz o mês nem que é valor **previsto** de todos os status | `resumo_cards_section.dart` |
| BUG-02 | "Total a receber" não diz que soma **todos os meses**; a conta está na Page, não num UseCase/entidade | `plantoes_pendentes_page.dart:109` |
| BUG-03 | Com o chip **PAGO** (ou PARCIAL/CANCELADO) selecionado, o card continua "Total a receber" e mostra R$ 0,00 sobre uma lista de plantões pagos | `plantoes_pendentes_page.dart:109` |
| BUG-04 | Histórico agrupa por **data do plantão** (`s.data`), mas Home/Financeiro/Relatórios agrupam por **competência** (`mesReferencia`). Um plantão de 28/10 com competência novembro aparece em "OUTUBRO" no Histórico e conta em novembro na Home. Provável causa de "3 registros" na Home contra 2 itens em NOVEMBRO no Histórico | `plantoes_pendentes_page.dart:67` |
| BUG-05 | Lista vazia sem nenhum plantão troca a página inteira por `PendentesEmptySection`, o que esconde a busca, os chips e o card (viola a LEI 4) | `plantoes_pendentes_page.dart:97-99` |
| BUG-06 | Chips misturam caixa: `Todos` contra `PENDENTE`, `PAGO`… | `_buildStatusChips` |

> **A confirmar no banco:** a hipótese do BUG-04 é que existe um 3º plantão com `competencia = 2026-11` e `data` em outro mês, valor esperado R$ 84,00 (1.383,96 − 399,96 − 900,00). Validar com
> `select data, competencia, status, valor_esperado from servicos where user_id = '<id>' and (competencia >= '2026-11-01' or data >= '2026-11-01');`

## 2. Objetivos

- [ ] Todo valor monetário exibido diz **o período** e **o que soma** (rótulo + subtítulo).
- [ ] "Saldo pendente" (Home) e "A receber" (Histórico, sem filtro) **mostram o mesmo número**, vindo da mesma função de domínio.
- [ ] Histórico agrupa por competência, igual ao restante do app.
- [ ] O card do Histórico acompanha o chip selecionado.

### Fora de Escopo

- Redesenho visual completo da Home (fica para a spec de UX/design-slop).
- Seletor de mês no Histórico.

## 3. Histórias de Usuário

| ID | Como... | Quero... | Para... |
| :-- | :-- | :-- | :-- |
| US-01 | plantonista | ver na Home quanto vou faturar neste mês e quanto ainda falta receber | saber se o mês está fechando |
| US-02 | plantonista | que o "a receber" do Histórico bata com o da Home | confiar nos números |
| US-03 | plantonista | filtrar por PAGO e ver quanto já recebi | conferir recebimentos |

## 4. Requisitos Funcionais

| ID | Descrição | Prioridade | História |
| :-- | :-- | :-- | :-- |
| RF-01 | Card "Plantões" da Home vira **"Previsto em <mês>"** com subtítulo `N plantões · R$ X recebidos` | Must | US-01 |
| RF-02 | Criar `TotaisPlantoes.calcular(List<Servico>)` no domínio (`plantoes/domain/entities/`) com `aReceber`, `recebido` e `previsto`. Home (`saldoPendente`) e Histórico usam **só** ela | Must | US-02 |
| RF-03 | O card do Histórico muda de rótulo conforme o chip: Todos/Pendente/Atrasado/Divergente → "A receber (todos os meses)"; Pago/Parcial → "Recebido (todos os meses)", somando `valorRecebidoReal`; Cancelado → oculta o valor | Must | US-03 |
| RF-04 | Histórico agrupa por `Servico.mesReferencia` (competência). Quando a competência for diferente da data, o item mostra a etiqueta `competência nov/2026` | Must | US-02 |
| RF-05 | Sem nenhum plantão: busca, chips e card continuam visíveis, e o `ClinicalEmptyState` aparece só na região da lista | Must | — |
| RF-06 | Chips em caixa única: `TODOS` em maiúsculas, igual a `StatusServicoExtension.label` e aos badges | Could | — |

## 5. Requisitos Não Funcionais

- **Desempenho:** sem nova consulta ao Supabase; os cálculos rodam sobre a lista já carregada.
- **Localização:** pt-BR, `R$`, meses por extenso com `DateFormat('MMMM yyyy', 'pt_BR')`.

## 6. Regras de Negócio

| ID | Regra | Exemplo |
| :-- | :-- | :-- |
| RN-01 | **A receber** = Σ `valorEsperado` dos plantões com `aReceber`, em todos os meses | 399,96 + 900,00 + 120,00 = 1.419,96 |
| RN-02 | **Previsto do mês** = Σ `valorEsperado` dos plantões não cancelados cuja competência é o mês (ADR-0005) | nov/2026 = 1.383,96 |
| RN-03 | **Recebido** = Σ `valorRecebidoReal` dos plantões PAGO e PAGO_PARCIAL | — |
| RN-04 | O mês de um plantão é sempre `mesReferencia` (competência ?? data). Proibido usar `s.data` para agrupar ou filtrar por mês | — |
| RN-05 | Invariante: `saldoPendente` (Home) == "A receber" do Histórico sem busca e com o chip Todos | teste de contrato |

## 7. Modelo de Dados

Sem migration. Nova entidade de domínio:

```dart
class TotaisPlantoes {
  final double aReceber;   // RN-01
  final double recebido;   // RN-03
  final double previsto;   // Σ valorEsperado, sem cancelados
  final int quantidade;    // sem cancelados
  factory TotaisPlantoes.calcular(Iterable<Servico> plantoes);
}
```

`ResultadoMensal.calcular` passa a usar `TotaisPlantoes` internamente para `totalRecebido`, `totalPrevisto` e `quantidadePlantoes`.

## 8. Arquitetura da Solução

| Camada | Mudança |
| :-- | :-- |
| Domain | `TotaisPlantoes` (nova); `ObterResumoFinanceiroUseCase` troca o loop manual por `TotaisPlantoes.calcular(todos).aReceber` |
| Presentation | `PlantoesPendentesState` ganha `totais` (calculado no Notifier em `_aplicarFiltros`), e a Page para de fazer `fold`. `PlantaesTotalizadorCard` recebe `rotulo` e `valor` (continua widget puro, e o nome `Plantaes` vira `Plantoes`) |
| Sincronia | Sem mudança; `notificarMutacaoFinanceira` já invalida os dois providers |

## 9. UI / UX

```
Home                                   Histórico (chip Todos)
┌──────────────────────────┐           ┌──────────────────────────────┐
│ 💼 Previsto em novembro   │           │ A receber · todos os meses    │
│ R$ 1.383,96              │           │ R$ 1.419,96                   │
│ 3 plantões · R$ 84 receb.│           │ 3 plantões pendentes          │
└──────────────────────────┘           └──────────────────────────────┘
┌──────────────────────────┐
│ ⏳ Saldo pendente         │  ← mesmo número do Histórico
│ R$ 1.419,96              │
└──────────────────────────┘
```

| Estado | Comportamento esperado |
| :-- | :-- |
| Loading | Indicador; app bar visível |
| Data | Card com rótulo coerente com o chip; grupos por competência |
| Empty | Busca, chips e card (R$ 0,00) visíveis; `ClinicalEmptyState` só na lista |
| Error | `PendentesErrorSection` com "Tentar novamente" |

## 10. Critérios de Aceite

```gherkin
Cenário: Home e Histórico concordam no valor a receber
  Dado plantões pendentes de 399,96 (nov), 900,00 (nov) e 120,00 (out)
  Quando abro a Home e o Histórico com o chip "Todos"
  Então "Saldo pendente" e "A receber · todos os meses" mostram R$ 1.419,96

Cenário: Card da Home diz o período
  Dado o mês atual novembro/2026
  Então o card de plantões tem o título "Previsto em novembro"

Cenário: Filtro PAGO
  Dado um plantão pago com valorRecebidoReal 84,00
  Quando seleciono o chip "Pago"
  Então o card mostra "Recebido · todos os meses" com R$ 84,00

Cenário: Competência diferente da data
  Dado um plantão de 28/10/2026 com competência 11/2026
  Então ele aparece no grupo "NOVEMBRO 2026" com a etiqueta "competência nov/2026"

Cenário: Usuário sem plantões
  Dado nenhum plantão cadastrado
  Então a busca, os chips e o card continuam visíveis
  E o ClinicalEmptyState aparece só abaixo do card
```

## 11. Estratégia de Testes

- [ ] Unitário de `TotaisPlantoes.calcular` (todos os status, cancelado, parcial).
- [ ] Teste de contrato RN-05: mesma lista → `ObterResumoFinanceiroUseCase.saldoPendente == PlantoesPendentesNotifier.state.totais.aReceber`.
- [ ] Widget tests do Histórico: 4 estados + troca de rótulo por chip + agrupamento por competência.
- [ ] Widget test da Home: título "Previsto em <mês>".

## 12. Riscos e Questões em Aberto

| # | Risco / Pergunta | Mitigação / Responsável |
| :-- | :-- | :-- |
| 1 | O card da Home deve mostrar o **previsto** do mês ou o **recebido**? | **Decidido (2026-11-11): previsto**, com o recebido no subtítulo |
| 2 | Confirmar no banco o plantão de R$ 84,00 (BUG-04) | Rodar a query da seção 1 |

## 13. Histórico de Alterações

| Data | Autor | Alteração |
| :-- | :-- | :-- |
| 2026-11-11 | Inácio Antônio | Criação a partir dos prints Home × Histórico |
| 2026-11-11 | Inácio Antônio | Implementada. A Home também passou a dizer o mês em "Saldo de <mês>" e "Despesas em <mês>", e "Saldo pendente" virou "A receber · todos os meses", o mesmo texto do Histórico |
| 2026-11-14 | Inácio Antônio | Home volta aos títulos curtos do visual original ("Plantões", "Despesas", "Saldo pendente (a receber)"); o mês fica no texto de apoio ("3 previstos em novembro", "2 em novembro"), mantendo a R1. Cards de baixo com a mesma altura |
