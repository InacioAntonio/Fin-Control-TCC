# Plan: Histórico de recebimentos e glosas

> **Spec:** [`docs/specs/2026-11-11-historico-recebimentos-e-glosas.md`](../specs/2026-11-11-historico-recebimentos-e-glosas.md)
> **Branch:** `feat/historico-recebimentos`
> **Status:** Executado (fases 1 a 6); falta o merge em `teste-fases-1`

---

## Regras de execução

1. **Só o que a spec pede.** Se aparecer algo fora dela, eu anoto e pergunto; não implemento.
2. **Reaproveitar antes de criar:** `RecebimentoInfoCard`, `RecebimentoFeedbackCard`, `ClinicalTextField`, `ConfirmationModal`, `ClinicalEmptyState`, `notificarMutacaoFinanceiraRef`, a rota `registrarRecebimento`.
3. **Teste primeiro** em cada passo. Cada fase termina com `dart analyze` 0 issues, os testes passando e um commit.
4. **Banco:** escrevo o `.sql` em `supabase/migrations/` (padrão do repositório), **mostro para você**, ensaio em `BEGIN … ROLLBACK` e só então aplico via MCP.

## Fase 1: Regra no domínio
- `Recebimento`, `SituacaoGlosa { reconhecida, contestada }`.
- `ResumoRecebimentos.calcular(esperado, cancelado, lancamentos)` → recebido, glosaReconhecida, glosaContestada, saldoAberto, status (RN-04).
- Validação RN-02 (erros por campo).
- **Testes:** C1–C9 e os casos de validação.
- **Commit:** `feat(plantoes): regra de recebimentos e glosas`

## Fase 2: Banco ⏸
- `supabase/migrations/20261112000000_recebimentos_e_glosas.sql`: tabela, CHECKs, índices, RLS, `servico.glosa_contestada`, função + gatilho, migração dos dados (RN-08).
- ⏸ **Mostro o SQL e espero sua aprovação.**
- Ensaio em `BEGIN … ROLLBACK`: C1–C9 (têm que bater com a fase 1), RLS e conferência do recebido antes e depois.
- Aplicar e rodar `get_advisors` (sem alerta novo).
- **Commit:** o arquivo `.sql`.

## Fase 3: Dados e UseCases
- `RecebimentoModel`, `IRecebimentoRepository` / `RecebimentoRepositoryImpl` (listar por plantão, listar por competência, criar, atualizar, excluir).
- `ServicoModel`/`Servico`: `glosaContestada` e `saldoAberto`.
- UseCases: `RegistrarRecebimento`, `EditarRecebimento`, `ExcluirRecebimento` e `ObterRecebimentosDoMes`; registro no GetIt.
- Remover `ConfirmarRecebimentoUseCase`, `ContestarDivergenciaUseCase`, `CalcularStatusRecebimentoUseCase`, `atualizarRecebimento` e `registrarContestacao`.
- **Testes:** UseCases (mocktail).
- **Commit:** `feat(plantoes): repositório e casos de uso de recebimentos`

## Fase 4: Totais e saldo
- `TotaisPlantoes.aReceber` = Σ `saldoAberto`.
- `ResultadoMensal` recebe os lançamentos do mês (`totalRecebido` e `recebidoPorTipo`).
- Ajustar quem monta: `ObterResumoFinanceiroUseCase`, Relatórios, Financeiro e metas.
- ADR-0006 (curto) e glossário do `RULES.md`.
- **Testes:** totais, `ResultadoMensal`, testes de consistência existentes e a integração Home × Histórico.
- **Commit:** `refactor(financeiro): recebido do mês vem dos lançamentos`

## Fase 5: Telas
- `recebimentosDoPlantaoProvider(servicoId)` + notifiers de mutação.
- `RegistrarRecebimentoPage` vira a tela de recebimentos (resumo + lista + "+ Novo recebimento"), na mesma rota.
- Formulário de lançamento (casca Consumer + formulário puro); item da lista com editar/excluir.
- Divergências: "Contestar" abre a tela de recebimentos.
- Remover `RegistrarRecebimentoSheet`.
- **Testes:** 4 estados, erro de motivo, confirmação de exclusão.
- **Commit:** `feat(plantoes): tela de recebimentos com histórico`

## Fase 6: Fechamento ⏸
- Auditoria da LEI 5, `dart analyze`, todos os testes (arquivo por arquivo) e `get_advisors`.
- ⏸ **Você valida no emulador.**
- Spec → Implementada; merge em `teste-fases-1`.
