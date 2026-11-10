# Plan: <Nome da Entrega>

> **Status:** Planejado | Em andamento | Concluído | Bloqueado
> **Autor:** <nome>
> **Data:** AAAA-MM-DD
> **Spec:** `docs/specs/<nome>.md`
> **Branch:** `feature/<nome>`
> **Estimativa total:** <ex: 3 dias>

---

## 1. Resumo

<!-- 2-3 frases: o que será entregue e qual o resultado final visível ao usuário. -->

## 2. Pré-requisitos

- [ ] Spec aprovada
- [ ] ADRs necessários aceitos: ADR-NNNN
- [ ] Migration aplicada no Supabase (local/remoto)
- [ ] Dependências novas no `pubspec.yaml`: <pacote@versão ou "nenhuma">

## 3. Arquivos Impactados

| Ação | Caminho | Observação |
| :-- | :-- | :-- |
| Criar | `lib/features/<f>/domain/usecases/<x>_usecase.dart` | |
| Alterar | `lib/core/di/injection.dart` | Registrar UseCase/Repository |
| Alterar | `lib/features/<f>/presentation/providers/<f>_providers.dart` | |
| Criar | `test/features/<f>/...` | |

## 4. Fases de Execução

> Cada fase deve terminar com o app compilando e os testes passando (commit atômico).

### Fase 1 — Data & Domain

- [ ] Migration `supabase/migrations/...sql`
- [ ] Entidade + Model (`fromJson`/`toJson`)
- [ ] Interface do Repository + Impl
- [ ] UseCase(s)
- [ ] Registro no GetIt
- [ ] Testes unitários dos UseCases

**Commit:** `feat(<f>): <descrição>`

### Fase 2 — Estado (Riverpod)

- [ ] `AsyncNotifier` com `AsyncValue.guard`
- [ ] Invalidações de providers dependentes após mutações
- [ ] Testes do Notifier com `ProviderContainer`

**Commit:** `feat(<f>): <descrição>`

### Fase 3 — UI

- [ ] Page/Tab (`ConsumerWidget`) — único ponto com `ref`
- [ ] Widgets puros (`StatelessWidget`) recebendo dados + callbacks
- [ ] Renderização via `.when(...)` / `switch` exaustivo
- [ ] Empty state restrito à sub-região (Lei 4)
- [ ] Widget tests dos 4 estados

**Commit:** `feat(<f>): <descrição>`

### Fase N — <...>

## 5. Plano de Verificação

```powershell
dart analyze
flutter test
flutter run
```

- [ ] Fluxo manual: <passo a passo do caminho feliz>
- [ ] Fluxo manual: <caso de erro / lista vazia>

## 6. Checklist de Auto-Auditoria (Lei 5)

- [ ] Nenhum arquivo em `lib/shared/widgets/` ou `*_card/_item/_chart/_header.dart` importa `flutter_riverpod` ou `get_it`
- [ ] Nenhum `bool _isLoading` / `_isSaving` / `String? _erro` com `setState` assíncrono
- [ ] Nenhum `getIt<...>()` dentro de Widget
- [ ] `dart analyze` → 0 issues
- [ ] `flutter test` → 100% passando, com testes de loading/data/empty/error

## 7. Rollback

<!-- Como desfazer se der errado: reverter commits, migration de down, flag desligada... -->

## 8. Riscos e Bloqueios

| Risco | Probabilidade | Impacto | Mitigação |
| :-- | :-- | :-- | :-- |
| | Baixa/Média/Alta | | |

## 9. Diário de Execução

| Data | Fase | Nota |
| :-- | :-- | :-- |
| AAAA-MM-DD | 1 | |
