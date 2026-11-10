# ADR-0005: Fonte única da verdade para o saldo mensal

> **Status:** Aceito
> **Data:** 2026-11-10
> **Decisores:** Inácio Antônio
> **Spec/Plan relacionados:** [`AGENTS.md`](../../AGENTS.md); [ADR-0004](0004-varias-metas-de-economia-por-mes.md)

---

## Contexto

Ao testar as metas no emulador, a Home mostrava **saldo R$ 47,00** e o Financeiro **−R$ 13,00** para
o mesmo mês. O rastreio mostrou que o app tinha **três regras diferentes** para "receita" e "saldo":

| | Home | Financeiro | Relatórios |
|---|---|---|---|
| Conta como receita | recebido de PAGO **e** PAGO_PARCIAL | recebido só de PAGO | **previsto** de todos os plantões (inclusive cancelados) |
| Mês do plantão | data **ou** competência (podia cair em dois meses) | só a data | data ou competência |
| Saldo | recebido − despesas | recebido − despesas | previsto − despesas |

Além disso, a meta de economia comparava o **saldo** na barra de progresso, mas as notificações de
alerta e de "meta atingida" comparavam o total de **despesas** com o valor da meta (gastar R$ 1.000
disparava "Meta atingida!").

PAGO_PARCIAL é frequente: o app o gera sempre que há glosa ou o valor recebido fica abaixo do
esperado. O Financeiro, portanto, subcontava quem recebe com glosa. O campo `dataPagamento` existe
na entidade, mas nunca é preenchido; já a `mesCompetencia` é informada pelo usuário ao confirmar o
recebimento.

## Drivers da Decisão

- Um número só para o saldo do mês em todas as telas (Home, Financeiro, Relatórios, metas)
- Não depender de dado que o app não coleta (`dataPagamento`)
- A regra deve viver no domínio e ser testada por contrato, para a divergência não voltar
- Uma meta de **economia** deve medir economia, não gasto

## Opções Consideradas

### Saldo = recebido − despesas (decidida)

- ✅ Prós: mede dinheiro que de fato entrou; é o que "economia" significa para a meta.
- ❌ Contras: plantões ainda pendentes não aumentam o saldo (aparecem à parte como "a receber").

### Saldo = previsto − despesas

- ✅ Prós: mostra o potencial do mês.
- ❌ Contras: a economia pode existir só no papel; cancelados e atrasados distorcem.

### Mês do plantão: competência (decidida) × data do plantão × data do pagamento

- **Competência, com a data do plantão como reserva:** não exige dado novo e respeita o que o
  usuário já informa. Escolhida.
- Data do plantão: ignora a competência informada.
- Data do pagamento (regime de caixa): exigiria preencher `dataPagamento`, e os recebimentos
  antigos não têm esse dado.

## Decisão

**Saldo/economia do mês = recebido − despesas, com o plantão contado no mês da competência (ou da
data, se não houver competência).**

1. `Servico.foiRecebido` (PAGO ou PAGO_PARCIAL) e `Servico.mesReferencia` / `pertenceAoMes` são a
   definição única. Um plantão pertence a **um só** mês.
2. `ResultadoMensal.calcular(plantoesDoMes, despesasDoMes)`
   (`financeiro_dashboard/domain/entities/resultado_mensal.dart`) é o único cálculo de recebido,
   despesas, saldo e agrupamentos por tipo/categoria.
3. **Home** (`ObterResumoFinanceiroUseCase`), **Financeiro** (`BuscarDashboardUseCase`) e
   **Relatórios** (`GerarRelatorioPlantoesUseCase`, `MesComparativo.saldo`) consomem essa regra. O
   datasource do Financeiro deixou de consultar receitas e despesas: só cuida das metas.
4. `ObterPlantoesMensaisUseCase` filtra por `pertenceAoMes`.
5. **Relatórios** passam a excluir plantões `cancelado` e expõem `totalRecebido` ao lado do
   previsto (`total`); o saldo usa o recebido.
6. **Metas:** progresso, alerta e notificação usam o mesmo `saldo`. Os textos das notificações falam de **economia** (antes diziam "gastos").
7. O card "Plantões" da Home e o dos Relatórios usam o mesmo `ResultadoMensal`: **previsto**
   (`valorEsperado`) e **quantidade** dos plantões do mês, sem cancelados. O card "Saldo Pendente"
   conta só os plantões `aReceber` (pendente, atrasado, divergente) de todos os meses. Antes, um
   único campo (`quantidadePlantoes`) contava todos os plantões de todos os meses e alimentava os
   dois cards.

## Consequências

- **Positivas:**
  - Home, Financeiro e Relatórios mostram o mesmo saldo para os mesmos dados.
  - PAGO_PARCIAL deixa de sumir do Financeiro.
  - A barra, o alerta e a notificação da meta concordam entre si.
- **Negativas / Trade-offs aceitos:**
  - Valores que antes apareciam podem mudar: o saldo do Financeiro sobe (inclui PAGO_PARCIAL), e o
    dos Relatórios cai (previsto → recebido).
  - Plantões com competência diferente da data mudam de mês nas telas que usavam só a data.
  - Plantões pendentes não entram no saldo; ficam em "a receber" e no "previsto" dos Relatórios.
- **Ações decorrentes:**
  - Novas telas ou relatórios que mostrem saldo, receita ou economia **devem** usar
    `ResultadoMensal`; reimplementar a regra é violação deste ADR.
  - Se o regime de caixa virar necessidade, preencher `dataPagamento` ao confirmar recebimento e
    registrar a mudança em novo ADR.

## Conformidade

- O teste de contrato `test/features/financeiro_dashboard/domain/consistencia_saldo_test.dart`
  alimenta Home, Financeiro, Relatórios e metas com os mesmos dados (inclui PAGO_PARCIAL,
  competência ≠ data, cancelado e despesa fora do mês) e exige o mesmo saldo. Reintroduzir o bug
  original (PAGO_PARCIAL fora do recebido) faz esse teste falhar.
- Regras de `Servico` testadas em `test/features/plantoes/domain/entities/servico_regras_mes_test.dart`.
- Revisão rejeita soma de receita ou saldo fora de `ResultadoMensal`.

## Referências

- [ADR-0004](0004-varias-metas-de-economia-por-mes.md) — registrou a inconsistência original
- `lib/features/financeiro_dashboard/domain/entities/resultado_mensal.dart`
