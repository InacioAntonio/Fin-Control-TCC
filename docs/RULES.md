# Fin-Control — Regras de Números, Rótulos e Consistência

> Complementa o `AGENTS.md` (as Leis 1-5 tratam de arquitetura; este arquivo trata de **números que aparecem para o usuário**).
> Status: **OBRIGATÓRIO**. Toda PR que mostra valor em R$ deve passar pelo checklist do final.

## R1 — Todo valor tem período e significado no rótulo

Um card ou total que mostra `R$` precisa dizer **de quando** e **o que** ele soma.

- ✅ `Previsto em novembro`, `A receber · todos os meses`, `Recebido em outubro`
- ❌ `Plantões`, `Total`, `Valor` (sozinhos)

Se dois números da mesma tela, ou de telas vizinhas, podem ser diferentes, os rótulos precisam explicar a diferença.

## R2 — Glossário único de valores (não invente outro)

| Termo na UI | Definição | Fonte única no código |
| :-- | :-- | :-- |
| **Previsto** | Σ `valorEsperado`, sem cancelados | `TotaisPlantoes.previsto` / `ResultadoMensal.totalPrevisto` |
| **Recebido (do mês)** | Σ `valorRecebido` dos lançamentos (`Recebimento`) com competência no mês (ADR-0006) | `ResultadoMensal.totalRecebido` |
| **Recebido (do plantão)** | Σ dos lançamentos do plantão | `ResumoRecebimentos.recebido` / `Servico.valorRecebidoReal` (gatilho) |
| **Saldo em aberto** | máx(0, esperado − recebido − glosa reconhecida); a glosa contestada continua em aberto | `ResumoRecebimentos.saldoAberto` / `Servico.saldoAberto` |
| **Glosa reconhecida / contestada** | Reconhecida: perda aceita, fecha a conta. Contestada: continua devida (plantão DIVERGENTE) | `Recebimento.situacaoGlosa` |
| **A receber / Saldo pendente** | Σ saldo em aberto dos plantões não cancelados (inclui o que falta de pagamento parcial) | `TotaisPlantoes.aReceber` |
| **Saldo do mês** | Recebido − Despesas, por competência (ADR-0005) | `ResultadoMensal.saldo` / `ResultadoMensal.saldoDe(...)` |
| **Despesas** | Σ `Despesa.valor` do mês | `TotaisDespesas.total` / `ResultadoMensal.totalDespesas` |
| **Maior gasto** | Categoria com maior Σ no mês (ignora filtros da tela) | `TotaisDespesas.categoriaMaiorGasto` |
| **Previsto dos plantões importados** | Σ do valor que será gravado (valor/hora em centavos × horas) nas linhas que entram na importação, sem cancelados | `SelecaoImportacao.somaPrevista` |

`valorLiquidoPrevisto` é apenas um alias de `valorEsperado`. Em código novo, use `valorEsperado`.

## R3 — Proibido calcular dinheiro na camada de apresentação

- Nada de `fold`, `reduce`, `sum` nem loop somando valores em `Page`, `Tab`, `Widget` ou `Notifier`.
- O Notifier **chama** a função de domínio (`TotaisPlantoes.calcular`, `ResultadoMensal.calcular`) e guarda o resultado no estado.
- Ao criar um total novo, adicione a função no domínio, uma linha na tabela do R2 e um teste unitário.

## R4 — Status agrupados só pelos getters da entidade

Use `Servico.aReceber`, `Servico.foiRecebido` e `status != cancelado`.
Proibido repetir listas de status na mão (`status == pendente || status == atrasado ...`) fora de `servico.dart`.

## R5 — Mês é sempre competência

- Para agrupar, filtrar ou comparar um plantão por mês, use `Servico.mesReferencia` / `pertenceAoMes(mes)`.
- `Servico.data` serve **apenas** para exibir a data do plantão.
- Se a competência for diferente da data, a UI mostra a etiqueta `competência mmm/aaaa`.

## R6 — Invariantes entre telas têm teste de contrato

Quando duas telas mostram o mesmo conceito, um teste garante que os números são iguais:

| Invariante | Telas |
| :-- | :-- |
| Saldo pendente == A receber (chip Todos, sem busca) | Home × Histórico |
| Saldo do mês == Saldo de Relatórios == Saldo do Financeiro (mesmo mês) | Home × Relatórios × Financeiro |
| Quantidade de plantões do mês == itens do grupo do mês no Histórico (sem cancelados) | Home × Histórico |

## R7 — O rótulo acompanha o filtro

Se um filtro (chip, busca, tipo) muda o que a lista mostra, o card de total precisa mudar o rótulo junto, ou deixar claro que ignora o filtro. Proibido exibir "A receber R$ 0,00" sobre uma lista de plantões pagos.

## R8 — Vocabulário e caixa consistentes

- Status na UI sempre vêm de `StatusServicoExtension.label`. Chips e badges da mesma tela usam a mesma caixa (hoje MAIÚSCULAS: `TODOS`, `PENDENTE`, `PAGO`).
- "Plantão" é o termo voltado ao usuário. `Servico` (entidade) é o plantão executado; `TipoServico` é o local/valor-base. Na UI, nunca "serviço" para se referir a um plantão.
- Moeda sempre `NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$')`.

## R9 — Bug de número começa por spec

Divergência de valor entre telas → crie `docs/specs/AAAA-MM-DD-<nome>.md` a partir de `docs/templates/SPEC_TEMPLATE.md`, com:
1. Tabela "tela × rótulo × valor × fórmula real (arquivo:linha)".
2. Regra correta (referenciando o R2).
3. Cenário Gherkin com números concretos.

## R10 — Vírgula decimal (padrão pt-BR) em todo número visível

Todo número que o usuário **vê ou digita** usa vírgula decimal e ponto de milhar: `1.234,56`, `12,5`, `33,3%`. Nunca `1234.56`, `12.5` ou `33.3%`.

| Momento | Como fazer | Proibido |
| :-- | :-- | :-- |
| Exibir dinheiro | `NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$')` (R8) | `toStringAsFixed`, `'R\$ $valor'` |
| Exibir número com casas decimais | `NumberFormat.decimalPattern('pt_BR')` | `toString()`, `'$valor'` |
| Exibir percentual | `NumberFormat.decimalPercentPattern(locale: 'pt_BR', decimalDigits: 1)` | `'${pct.toStringAsFixed(1)}%'` |
| Pré-preencher campo de valor | `formatarMoedaCampo(valor)` (`lib/core/helpers/moeda_parser.dart`) | `valor.toStringAsFixed(2)` |
| Ler campo digitado | `tryParseMoeda` / `parseMoeda` (mesmo arquivo) | `double.parse` / `double.tryParse` no texto |

- Exceção: inteiro garantido pode usar `toStringAsFixed(0)` (`12h`, `40%`).
- Dica e erro de campo também com vírgula: "Ex.: 1.500,00", "Informe um valor maior que 0,00".
- Não se aplica a dado interno que não aparece na tela (JSON do Supabase, arredondamento no domínio), onde o `double` usa ponto.
- Vale também para exportação (CSV/XLSX/PDF) quando o valor for texto destinado ao usuário.

---

## Checklist de PR (números)

- [ ] Todo `R$` novo ou alterado tem período e significado no rótulo (R1).
- [ ] Nenhum `fold`/soma de dinheiro em `presentation/` (R3). Verificar com `grep -rn "fold(" lib/features/*/presentation`.
- [ ] Nenhum agrupamento por `.data.month` / `format(s.data)` para mês (R5).
- [ ] Invariantes do R6 afetados têm teste.
- [ ] Número visível ou pré-preenchido com vírgula decimal; campo lido por `tryParseMoeda` (R10). Verificar com `grep -rn "toStringAsFixed" lib/features/*/presentation`.
- [ ] Design conferido com o Stitch (*Doctor Shift Dashboard*) quando a tela tiver referência lá.
