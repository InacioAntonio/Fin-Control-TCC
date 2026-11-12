# Plan: Histórico de recebimentos e glosas

> **Spec:** [`docs/specs/2026-11-11-historico-recebimentos-e-glosas.md`](../specs/2026-11-11-historico-recebimentos-e-glosas.md) (Em revisão)
> **Branch:** `feat/historico-recebimentos` (a partir de `teste-fases-1`)
> **Status:** Aguardando aprovação
> **Migration:** sim (tabela `recebimento`, gatilho, colunas novas em `servico`, migração de dados)

---

## Princípios

1. **Regra antes de código.** A tabela C1–C10 da spec é o contrato; domínio e gatilho são testados contra ela.
2. **Fases que mantêm o app funcionando.** No fim de cada fase o app compila, os testes passam e dá para commitar. Nenhuma fase deixa o app pela metade.
3. **Banco só com aprovação.** O SQL da migration é mostrado antes de ser aplicado. Primeiro roda dentro de `BEGIN … ROLLBACK` (ensaio), depois via `apply_migration`.
4. **Uma escrita do agregado:** o gatilho. O app só escreve em `recebimento`.
5. **Sem widget novo quando já existe um** (`ConfirmationModal`, `ClinicalTextField`, `ClinicalEmptyState`, `RecebimentoInfoCard`, `RecebimentoFeedbackCard`).
6. Leis 1–5 do `AGENTS.md`, com auditoria no fim de cada fase.

## Fase A: Regra pura no domínio (sem tocar no banco nem na UI)

| # | Passo | Arquivos | Teste |
| :-- | :-- | :-- | :-- |
| A1 | `Recebimento` (entidade) e `SituacaoGlosa { reconhecida, contestada, revertida }` | `plantoes/domain/entities/recebimento.dart` | — |
| A2 | `ResumoRecebimentos.calcular({esperado, cancelado, lancamentos})` → recebido, glosaReconhecida, glosaContestada, saldoAberto, excedente, status (RN-04) | `plantoes/domain/entities/resumo_recebimentos.dart` | `resumo_recebimentos_test.dart` com **C1–C10**, um caso por teste |
| A3 | Validação de lançamento (RN-02) como função pura que devolve erros por campo | mesmo arquivo ou `validar_recebimento.dart` | casos: os dois zerados, glosa sem situação, contestada sem motivo |

**Commit:** `feat(plantoes): regra de recebimentos e glosas no domínio`. Nada muda para o usuário.

## Fase B: Banco (com sua aprovação)

| # | Passo | Detalhe |
| :-- | :-- | :-- |
| B1 | Escrever `supabase/migrations/20261112000000_recebimentos_e_glosas.sql` | Tabela, CHECKs, índices, RLS, `servico.valor_esperado` (gerada), `servico.glosa_contestada`, função `recalcular_recebimentos_servico` (`SECURITY INVOKER`, `set search_path = ''`), gatilho, migração de dados (RN-08), `NOTIFY pgrst` |
| B2 | **Mostrar o SQL para você** | Paro aqui até você aprovar |
| B3 | **Ensaio** em `BEGIN … ROLLBACK` via `execute_sql`: aplica a migration, roda C1–C10 e o teste de RLS, e confere que o recebido de cada plantão bate com o de antes | Nada fica gravado |
| B4 | Aplicar via `apply_migration` (passa a existir histórico de migrations) | — |
| B5 | Conferência pós-migração + `get_advisors` (security) | Nenhum alerta novo |

**Paridade:** os números de B3 devem bater 1:1 com os testes da A2. Qualquer diferença bloqueia a fase.

**Compatibilidade:** depois da fase B, o app antigo continua funcionando, porque as colunas de `servico` seguem com os mesmos nomes. O único risco é a página antiga escrever direto em `servico.valor_recebido_real`, coisa que o gatilho não vê. Por isso a fase C remove essa escrita logo em seguida, e as fases B e C ficam na mesma branch, sem merge entre elas.

## Fase C: Camada de dados e UseCases

| # | Passo | Arquivos |
| :-- | :-- | :-- |
| C1 | `RecebimentoModel` (json ↔ entidade) | `plantoes/data/models/recebimento_model.dart` |
| C2 | `IRecebimentoRepository` + `RecebimentoRepositoryImpl`: `listarPorServico`, `listarPorCompetencia(usuarioId, mes)`, `criar`, `atualizar`, `excluir` | `plantoes/domain/repositories/`, `plantoes/data/repositories/` |
| C3 | `ServicoModel` lê `glosa_contestada` e `valor_esperado`; `Servico` ganha `glosaContestada` e `saldoAberto` | `servico_model.dart`, `servico.dart` |
| C4 | UseCases: `RegistrarRecebimento` (valida RN-02, bloqueia cancelado), `EditarRecebimento`, `ExcluirRecebimento`, `ResolverContestacao(ganha \| perdida)`, `ObterRecebimentosDoMes` | `plantoes/domain/usecases/` |
| C5 | Registrar no GetIt; **remover** `ConfirmarRecebimentoUseCase`, `ContestarDivergenciaUseCase`, `atualizarRecebimento` e `registrarContestacao` do repositório | `injection.dart` e arquivos removidos |

**Testes:** UseCases com mocktail (validação, cancelado, resolução ganha e perdida).
**Commit:** `feat(plantoes): repositório e casos de uso de recebimentos`

## Fase D: Totais e saldo (fonte do recebido muda)

| # | Passo | Arquivos |
| :-- | :-- | :-- |
| D1 | `TotaisPlantoes.aReceber` = Σ `saldoAberto` (RN-03) e `quantidadeAReceber` = plantões com saldo > 0 | `totais_plantoes.dart` + teste com parcial |
| D2 | `ResultadoMensal.calcular` recebe os lançamentos do mês: `totalRecebido` = Σ por competência (RN-06); `recebidoPorTipo` agrupa pelo tipo do plantão do lançamento | `resultado_mensal.dart` |
| D3 | Ajustar quem monta o `ResultadoMensal`: `ObterResumoFinanceiroUseCase`, Relatórios, Financeiro e metas passam a buscar `ObterRecebimentosDoMes` | usecases de `dashboard`, `relatorios`, `financeiro_dashboard` |
| D4 | **ADR-0006**: recebimentos como fonte do recebido; agregado por gatilho | `docs/adr/0006-...md` |
| D5 | `RULES.md` R2: glossário com saldo em aberto, glosa reconhecida, contestada e revertida | `docs/RULES.md` |

**Testes:** `consistencia_saldo_test` (ADR-0005) adaptado; invariante R6 Home × Histórico com plantão parcial.
**Commit:** `refactor(financeiro): recebido do mês vem dos lançamentos`

## Fase E: Telas

| # | Passo | Arquivos |
| :-- | :-- | :-- |
| E1 | `recebimentosDoPlantaoProvider(servicoId)` (`AsyncNotifier`) + notifiers de mutação, todos chamando `notificarMutacaoFinanceiraRef` | `plantoes_providers.dart` |
| E2 | `RecebimentosPlantaoPage` (substitui `RegistrarRecebimentoPage` na **mesma rota**): resumo + histórico + "+ Novo recebimento"; empty conforme a LEI 4 | `pages/recebimentos_plantao_page.dart` |
| E3 | Formulário de lançamento: casca `RecebimentoFormSheet` (Consumer) + formulário puro (ADR-0002). Campos: valor, data do pagamento (hoje), competência (do plantão), glosa + situação (Reconhecida/Contestada) + motivo, NF, observações. Preview de status via `ResumoRecebimentos`. Aviso `warning` se passar do saldo em aberto | `widgets/recebimento_form_sheet.dart`, `widgets/recebimento_form.dart` |
| E4 | Item do histórico (widget puro) com editar/excluir (`showDeleteConfirmation`) | `widgets/recebimento_item.dart` |
| E5 | Divergências: listar plantões DIVERGENTE/PAGO_PARCIAL com glosa contestada; ações "Hospital pagou" e "Aceitar glosa" (RF-09) | `divergencias_tab.dart`, `divergencia_item_card.dart` |
| E6 | Remover `RegistrarRecebimentoSheet` (código morto) | — |

**Testes:** 4 estados da página; formulário (erros por campo, contestada sem motivo); item (callbacks); Divergências (as duas ações).
**Commit(s):** um por passo de tela.

## Fase F: Fechamento

1. Auditoria da LEI 5 (riverpod/get_it em widgets puros; `_isLoading` com `setState`).
2. `dart analyze` → 0 issues.
3. `flutter test`, arquivo por arquivo, em todas as pastas.
4. `get_advisors` (security e performance) sem alertas novos.
5. **Emulador:** pagar um plantão em duas partes; glosa reconhecida; glosa contestada → "Hospital pagou"; excluir um lançamento; conferir Home, Histórico, Financeiro e Relatórios.
6. Spec → Implementada. Merge em `teste-fases-1` **só com sua validação**.

## Ordem e pontos de parada

```
A (domínio) ──► B1–B2 ⏸ você aprova o SQL ──► B3–B5 ──► C ──► D ──► E ──► F ⏸ você valida no emulador ──► merge
```

## Riscos do plano

| Risco | Mitigação |
| :-- | :-- |
| Fase D muda números em 4 telas de uma vez | Testes de consistência rodando antes (baseline) e depois; os dados de teste (8 plantões) conferidos manualmente via SQL |
| Gatilho com erro deixa o plantão inconsistente | Ensaio B3 com rollback + paridade C1–C10 antes de aplicar |
| A página antiga escreve em `servico` entre as fases B e C | B e C na mesma branch; nenhum merge ou uso no emulador entre elas |
| Escopo grande para uma branch só | Commits por fase; se precisar, a fase E pode virar uma branch empilhada (`feat/historico-recebimentos-ui`) |
