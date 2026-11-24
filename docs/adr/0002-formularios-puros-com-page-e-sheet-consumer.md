# ADR-0002: Formulários puros com Page ou Sheet Consumer

> **Status:** Aceito
> **Data:** 2026-11-09
> **Decisores:** Inácio Antônio
> **Spec/Plan relacionados:** [`AGENTS.md`](../../AGENTS.md) — Leis 1, 2, 3 e 4; quita a dívida do [ADR-0001](0001-separar-getit-e-riverpod.md)

---

## Contexto

O [ADR-0001](0001-separar-getit-e-riverpod.md) listou 12 arquivos que violavam as Leis 1–3:
formulários e sheets chamavam `getIt<UseCase>()` direto e controlavam envio com
`bool _isLoading` / `_isSaving` + `try/catch/setState`. Em 2026-11-09 o usuário decidiu quitar
essa dívida (antes a decisão era só registrar).

Era preciso um padrão único e repetível para formulários, sem reescrever a validação por campo
(motor Zod, `lib/core/validation/zod.dart`) já existente.

## Drivers da Decisão

- Aderência às Leis 1, 2 e 3 do `AGENTS.md`
- Testabilidade dos 4 estados (loading, data, empty, error)
- Reuso do estado de envio (loading/erro) sem `setState` assíncrono
- Mudança incremental, sem alterar o comportamento visível

## Opções Consideradas

### Opção A — Cada formulário vira `ConsumerStatefulWidget`

- ✅ Prós: poucas mudanças de estrutura.
- ❌ Contras: viola a Lei 1 (Consumer em widget visual de feature); testes dependem de provider.

### Opção B — Formulário puro + Page ou Sheet `Consumer` com notifier de envio

- ✅ Prós: o formulário só recebe `isLoading` e `onSubmit` por construtor; testável sem Riverpod;
  loading e erro vêm do `AsyncValue`.
- ❌ Contras: mais arquivos (notifier de envio por ação) e `ref.listen` nas Pages/Sheets.

### Opção C — Não fazer nada (manter só o registro da dívida)

- ✅ Prós: nenhum retrabalho.
- ❌ Contras: mantém as violações e o `setState` assíncrono.

## Decisão

**Escolhemos a Opção B.**

1. **Formulários** (`LoginForm`, `RegisterForm`, `ProfileForm`, `TipoServicoForm`) e seções
   (`UltimosPlantoesSection`) são widgets puros: recebem `isLoading`/`isSaving`, dados e
   callbacks (`onSubmit`) por construtor. Validação por campo continua local e síncrona (Zod),
   o que a Lei 3 permite.
2. **Pages** (`LoginPage`, `RegisterPage`, `ProfilePage`) viram `ConsumerWidget`: leem o notifier
   de envio, repassam `isLoading` e reagem com `ref.listen` (snackbar, navegação).
3. **Bottom sheets** de formulário usam `ConsumerStatefulWidget` apenas na casca raiz (exceção
   da Lei 1). `AddCategoriaForm` → `AddCategoriaSheet` e `DespesaFormWidget` →
   `DespesaFormSheet`; `TipoServicoSheet` é a casca do `TipoServicoForm`.
4. **Notifiers de envio** são `AsyncNotifier` com `build()` síncrono (`FutureOr<void>`), para não
   nascerem em `loading`. Eles chamam `getIt<UseCase>()` e, no sucesso,
   `notificarMutacaoFinanceiraRef` (Regra 4 do `AGENTS.md`). Os criados foram: `signInProvider`,
   `signUpProvider`, `profileSaveProvider`, `usuarioAtualProvider`, `ultimosPlantoesProvider`,
   `registrarPlantaoProvider`, `confirmarRecebimentoProvider`, `tipoServicoSaveProvider` e
   `metaSaveProvider`.
5. `authenticated_user_mixin.dart` foi removido: o usuário atual vem de `usuarioAtualProvider`.
6. O `ValueNotifier` de `UltimosPlantoesSection` foi substituído por `ref.invalidate`.
7. O empty state de últimos plantões usa `ClinicalEmptyState` somente na sub-região da lista
   (Lei 4).

## Consequências

- **Positivas:**
  - Nenhum widget chama `getIt`; nenhum `State<T>` guarda `_isLoading`/`_isSaving`.
  - Formulários testáveis sem `ProviderScope`; Pages e Sheets testadas com providers sobrescritos.
  - Testes novos: `ultimos_plantoes_section`, `profile_page`, `registrar_recebimento_sheet`,
    `tipo_servico_sheet`, `definir_meta_sheet`, `despesa_form_sheet`; login e cadastro passaram a
    ser testados pela Page.
- **Negativas / Trade-offs aceitos:**
  - Um notifier de envio por ação de formulário.
  - Renomear `*_form` para `*_sheet` quando o widget é um bottom sheet, para se enquadrar na
    exceção da Lei 1 (os nomes de arquivo passam a carregar essa regra).
- **Ações decorrentes:**
  - Não há teste de logout da `DashboardPage`.
  - Novos formulários devem seguir este padrão.

## Conformidade

- Checklist da **Lei 5** do `AGENTS.md`.
- Auditoria por busca (ver [ADR-0001](0001-separar-getit-e-riverpod.md#conformidade)):
  ```bash
  grep -rlE "flutter_riverpod|get_it" lib/shared/widgets   # deve retornar vazio
  grep -rn "bool _is\(Loading\|Saving\)\|String? _erro" lib   # só validação síncrona local
  ```
- Rodar testes por pasta com `-j 1`: o `flutter test` completo é interrompido por um crash
  nativo intermitente do `flutter_tester` no Windows (não é falha do código).

## Referências

- Commits `1481824` (refatoração) e `6aa6906` (formatação separada)
- [ADR-0001](0001-separar-getit-e-riverpod.md)
