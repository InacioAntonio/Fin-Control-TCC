# ADR-0004: Permitir várias metas de economia por mês

> **Status:** Aceito
> **Data:** 2026-11-10
> **Decisores:** Inácio Antônio
> **Spec/Plan relacionados:** [`AGENTS.md`](../../AGENTS.md) — Leis 1, 2, 3 e 4; [ADR-0002](0002-formularios-puros-com-page-e-sheet-consumer.md)

---

## Contexto

A meta de economia permitia **uma única meta por mês**: a tabela `meta_economia` tinha
`UNIQUE (usuario_id, mes, ano)`, o `salvarMeta` fazia `upsert` nessa chave (criar e editar eram a
mesma ação), `DashboardData.meta` era um único objeto e não existia exclusão.

O usuário precisa de **várias metas no mesmo mês** (ex.: reserva de emergência, congresso,
especialização), além de **editar** e **excluir** cada uma.

## Drivers da Decisão

- Atender o uso real do plantonista (objetivos financeiros paralelos)
- Não perder as metas já cadastradas
- Aderência às Leis 1–4 do `AGENTS.md` (widget puro, estado em `AsyncNotifier`, empty state só na
  região da lista)
- Menor mudança possível sobre o cálculo de progresso já existente

## Opções Consideradas

### Opção A — Metas independentes, todas comparadas com a economia total do mês

- ✅ Prós: reaproveita `MetaEconomiaUtils` e `MetaEconomia.statusAlerta` sem mudança; simples de
  entender.
- ❌ Contras: duas metas somadas podem exigir mais do que o usuário economizou, e o app não avisa.

### Opção B — Metas em sequência (prioridade): a economia preenche a meta 1, depois a 2

- ✅ Prós: nunca "promete" a mesma economia duas vezes.
- ❌ Contras: exige campo de ordem/prioridade e nova regra de cálculo; maior que o necessário agora.

### Opção C — Cada meta com valor reservado (parcela da economia)

- ✅ Prós: modelo mais fiel a "potes" de dinheiro.
- ❌ Contras: exige o usuário alocar valores e uma nova entidade; maior complexidade de UI.

## Decisão

**Escolhemos a Opção A.**

1. **Banco:** a migration `20261110000000_meta_economia_varias_por_mes.sql` remove qualquer
   `UNIQUE` exatamente sobre `(usuario_id, mes, ano)` (o nome da constraint varia entre bancos) e
   cria o índice `idx_meta_economia_usuario_periodo`. **Metas existentes são mantidas**: cada uma
   passa a ser uma das metas do mês.
2. **Domínio:** `DashboardData.metas` (lista, ordem de criação). `SalvarMetaUseCase` cria quando
   não há `id` e atualiza quando há; `ExcluirMetaUseCase` é novo. O repositório passa a ter
   `criarMeta`, `atualizarMeta` e `excluirMeta`, no lugar do `salvarMeta` com `upsert`.
3. **Apresentação:** `MetaEconomiaSection` é widget puro com lista de cards (editar e excluir por
   meta) e botão "Nova meta" sempre visível. Sem metas, o `ClinicalEmptyState` ocupa **só** a
   região da lista (Lei 4). A `FinanceiroDashboardPage` abre o `DefinirMetaSheet` (com o `metaId`
   ao editar) e confirma a exclusão com `showDeleteConfirmationBottomSheet`. `MetaSaveNotifier`
   ganhou `id` opcional e `MetaDeleteNotifier` é novo.
4. **Notificações:** o controle de "já notificou" deixou de ser um par de flags do mês e passou a
   ser por meta (conjuntos de ids), para que cada meta notifique uma vez.

## Consequências

- **Positivas:**
  - Várias metas por mês, com criar, editar e excluir; nenhuma meta existente é perdida.
  - Cada meta tem barra, alerta e notificação próprios.
  - Cobertura: use cases, notifier (inclusive notificação por meta), seção, sheet e fluxo da
    página (criar, editar, excluir com confirmação e cancelar).
- **Negativas / Trade-offs aceitos:**
  - Como as metas são independentes, a soma delas pode superar a economia do mês; não há aviso.
  - **A migration é aplicada manualmente** no Supabase: o app novo depende dela. Sem ela, o banco
    antigo rejeita a segunda meta do mês por violar a constraint única.
  - Reverter a migration só é seguro se não houver meses com mais de uma meta.
- **Ações decorrentes:**
  - Aplicar `20261110000000_meta_economia_varias_por_mes.sql` no projeto Supabase.
  - **Inconsistência pré-existente, não alterada aqui:** a barra de progresso compara a *economia*
    (saldo = receitas − despesas) com a meta, mas as notificações comparam o total de *despesas*
    com a meta. Decidir qual é a semântica correta de "meta de economia" e alinhar os dois.
    > ✅ **Resolvida em 2026-11-10 pelo [ADR-0005](0005-fonte-unica-do-saldo-mensal.md):** a meta
    > mede o saldo (recebido − despesas) e as notificações passaram a usar o mesmo saldo.
  - Se o uso pedir, evoluir para a Opção B ou C com novo ADR.

## Conformidade

- Auditoria da Lei 5: nada em `lib/shared/widgets` importa Riverpod/GetIt;
  `MetaEconomiaSection` não importa Riverpod; `getIt<>` só em `providers/`, `core/di/` e
  `main.dart` (ADR-0003).
- Testes em `test/features/financeiro_dashboard/` (rodar por pasta com `-j 1`, ver ADR-0002).

## Referências

- `supabase/migrations/20260522_create_meta_economia.sql` (constraint original)
- [ADR-0002](0002-formularios-puros-com-page-e-sheet-consumer.md)
