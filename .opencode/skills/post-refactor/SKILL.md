---
name: post-refactor
description: Post-refactor clean-code and architecture check after recent refactors, Lote migrations, or merged PRs in Fin-Control (Flutter + Riverpod + GetIt + Supabase). Use when the user says "post-refactor", "after the refactor", "auditar lote", "clean code checks", or wants a focused sweep for regressions, Riverpod/GetIt boundary violations, infinite loading risks, Supabase schema drift, or flaky widget tests.
---

# Post-Refactor Clean-Code Sweep (Fin-Control Flutter Edition)

Use this skill after finishing a migration batch (Lote), a refactor, or a series of related commits. Keep the pass focused on the code that changed recently and on defects that refactors commonly leave behind.

Primary goal: answer, "Did we leave the touched Flutter/Supabase code cleaner, strictly aligned with AGENTS.md, and well covered by 4-state contract tests, or did we leave regressions and cleanup debt behind?"

## Scope

Pick the narrowest useful range:

1. If the user names a range or Lote, inspect the commits/working tree for that scope.
2. Else, inspect uncommitted changes (`git status`, `git diff`) or the last 3-8 related commits (`git log -n 8 --oneline`).
3. Group changed files by feature (`plantoes`, `dashboard`, `financeiro_dashboard`, `despesas`, `relatorios`, `auth`, `shared`).

Do not read the whole repository. Prefer cheap git commands and focused reads.

## Workflow

### 1. Establish the changed surface

Collect:
- commit range / modified files grouped by feature
- dependency (`pubspec.yaml`) or Supabase schema (`supabase/migrations/`) changes
- providers added/changed and legacy controllers removed
- unit and widget tests added/changed

### 2. Run the local Flutter safety gate

Run the project's mandatory checks:

```bash
git diff --check
flutter analyze
flutter test
```

If any check fails, classify it immediately as **BLOCKING**.

### 3. Review the changed code for refactor fallout & AGENTS.md compliance

For touched implementation files, check:

- **LEI 1 (Smart vs. Dumb Widgets):** Did any file in `lib/shared/widgets/` or reusable feature card/item/chart (`*_card.dart`, `*_item.dart`, `*_chart.dart`) import `flutter_riverpod` or `get_it`?
- **LEI 2 (GetIt vs. Riverpod Boundary):** Are any UI Controllers/ChangeNotifiers still registered in `injection.dart`, or is any Widget calling `getIt<...>()` directly?
- **LEI 3 (Ban Async setState):** Are there any leftover `bool _isLoading`, `bool _isSaving`, `String? _erro` with manual `setState` in `State<T>` instead of `AsyncNotifier` + `AsyncValue.guard` + `.when()`?
- **LEI 4 (Empty State Contract):** Does an empty list (`[]`) or zero balance (`R$ 0,00`) hide the page header, month selector (`< MÊS ANO >`), balance card, or primary CTA button?
- **Supabase & Serialization Safety:** Do `toJson`/`fromMap` changes match `supabase/migrations/*.sql` (preventing `PGRST204` errors)? Are there unsafe casts or null-check bangs (`!`) on nullable database fields?
- **Reactive Invalidation:** Do mutations (insert/update/delete) properly call `ref.invalidate(...)` on dependent providers (`resumoHomeProvider`, `financeiroDashboardProvider`, `plantoesPendentesProvider`, `divergenciasProvider`)?
- **Chart Safety (fl_chart):** Are empty lists and division-by-zero (`NaN` / `Infinity` in goal calculations) guarded with `.clamp(0.0, 1.0)`?

### 4. Review test quality and flake risk

Check whether changed behavior has focused tests. Look for:

- **Missing 4-state contract tests:** Every refactored Page/Tab must test `loading`, `data`, `empty` (verifying headers/selectors remain visible), and `error` (verifying retry button and no infinite loading).
- **Cross-test pollution:** Tests relying on shared mutable state in GetIt without resetting, or missing `ProviderScope(overrides: [...])`.
- **Wall-clock dependence:** Tests hardcoded to a specific month/day that break when `DateTime.now()` changes.
- **Flaky suites:** Tests that pass individually (`flutter test path/to/test.dart`) but fail when running the full suite (`flutter test`).

### 5. Classify findings

Use these severities:

- **BLOCKING:** infinite loading risk, failing `flutter analyze` or `flutter test`, violation of AGENTS.md laws (1-4), missing Supabase column migration (`PGRST204`), `fl_chart` crash risk, or cross-screen state desync.
- **SHOULD-FIX:** missing 4-state widget contract test, duplicated widget/tab logic, or fragile date/null handling.
- **NIT:** minor readability, unused private helpers, or documentation cleanup.
- **OBSERVATION:** verified healthy migration area with no required change.

Each finding must include:
- `file:line` when available
- why it matters
- concrete fix or next check

### 6. Fix policy

Do not automatically edit code unless the user explicitly asks to fix findings. Keep the review focused, then wait for confirmation before applying fixes.
