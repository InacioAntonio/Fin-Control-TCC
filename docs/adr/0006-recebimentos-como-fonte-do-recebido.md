# ADR-0006: Recebimentos como fonte do "recebido", com agregado mantido por gatilho

> **Status:** Aceito
> **Data:** 2026-11-12
> **Decisores:** Inácio Antônio
> **Spec/Plan relacionados:** [spec](../specs/2026-11-11-historico-recebimentos-e-glosas.md); [plano](../plans/2026-11-11-historico-recebimentos-e-glosas.md); [ADR-0005](0005-fonte-unica-do-saldo-mensal.md)

---

## Contexto

Cada plantão guardava um único recebimento nas próprias colunas (`valor_recebido_real`, `glosa`,
`nota_fiscal`...). Registrar de novo **sobrescrevia** o valor (pagamento em partes perdia dinheiro), a
data do pagamento nunca era gravada, toda glosa deixava o plantão PAGO_PARCIAL e o app gravava valor
e status em escritas separadas, o que permitia total e status divergirem.

## Decisão

1. **Cada pagamento é um lançamento** na tabela `recebimento` (1 plantão -> N lançamentos), com valor,
   data do pagamento, competência, nota fiscal, observações e glosa.
2. **O agregado do plantão** (`valor_recebido_real`, `glosa`, `glosa_contestada`, `data_pagamento`,
   `status`) é calculado **só por um gatilho no banco**, na mesma transação do lançamento. O app nunca
   escreve esses campos em `servico`.
3. **Glosa tem situação:** `RECONHECIDA` (perda aceita, fecha a conta) ou `CONTESTADA` (continua devida;
   o plantão fica DIVERGENTE). Retenção de imposto (ISS/IR/INSS) não é glosa: já sai do valor esperado.
4. **"A receber"** é o saldo em aberto (esperado − recebido − glosa reconhecida) de cada plantão não
   cancelado, o que inclui o que falta de um pagamento parcial.
5. **"Recebido do mês"** é a soma dos lançamentos cuja **competência** é o mês (mantém o ADR-0005).

A regra do status existe em Dart (`ResumoRecebimentos`) e em SQL (`recalcular_recebimentos_servico`).
Os casos C1 a C9 da spec são o contrato dos dois lados.

## Consequências

- Pagamento em partes soma; excluir ou editar um lançamento recalcula o plantão na hora.
- Uma regra em dois lugares (Dart e SQL): se uma mudar, a outra tem de mudar junto, e os testes dos
  casos C1 a C9 devem ser reexecutados nos dois.
- O banco passa a ter regra de negócio (gatilho); a migration fica em
  `supabase/migrations/20261112000000_recebimentos_e_glosas.sql`.
- `servico.motivo_contestacao` e `contestado_em` ficam sem uso (o conteúdo vai para o lançamento).
