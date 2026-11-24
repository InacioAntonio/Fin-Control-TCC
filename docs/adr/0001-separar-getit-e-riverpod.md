# ADR-0001: Separar GetIt (data/domain) e Riverpod (presentation)

> **Status:** Aceito
> **Data:** 2026-11-09 (formaliza decisão já praticada no código desde a migração para Riverpod)
> **Decisores:** Inácio Antônio
> **Spec/Plan relacionados:** [`AGENTS.md`](../../AGENTS.md) — Leis 1, 2 e 3

---

## Contexto

O Fin-Control começou (maio/2026) usando **GetIt para tudo**: repositórios, use cases e também
controllers de UI baseados em `ChangeNotifier` (ex: `PlantoesHistoricoController`, commit `2b8ba1f`).
Isso causou problemas concretos:

- **Estado fantasma entre sessões:** controllers singletons sobreviviam ao logout e exibiam dados
  do usuário anterior.
- **Sincronia manual entre telas:** após registrar um plantão ou recebimento era preciso chamar
  métodos como `controller.notificarAtualizacao()` em vários controllers, e esquecer um deixava
  Dashboard, Pendentes ou Divergências desatualizados.
- **`setState` assíncrono espalhado:** widgets com `bool _isLoading` / `String? _erro` e
  `try/catch/setState`, difíceis de testar e com risco de `setState` após `dispose`.
- **Testes de widget frágeis:** dependiam de registrar/limpar o GetIt global em cada teste.

Ao mesmo tempo, as camadas `data` e `domain` (SupabaseClient, repositórios, use cases) funcionam
bem com GetIt: são objetos sem estado de UI, criados uma vez e fáceis de mockar.

## Drivers da Decisão

- Reatividade declarativa entre telas (plantões ↔ dashboard ↔ relatórios ↔ despesas)
- Isolamento de estado por sessão de usuário
- Testabilidade dos 4 estados contratuais (loading, data, empty, error)
- Manter a Clean Architecture já existente sem reescrever data/domain
- Prazo do TCC: migração incremental, feature por feature

## Opções Consideradas

### Opção A — Manter GetIt + ChangeNotifier para tudo

- ✅ Prós: nenhuma migração; uma única ferramenta.
- ❌ Contras: mantém os estados fantasmas, a sincronia manual e o `setState` assíncrono.

### Opção B — Riverpod para tudo (inclusive repositórios e use cases como providers)

- ✅ Prós: uma única ferramenta; overrides nativos em testes.
- ❌ Contras: exige reescrever toda a injeção de data/domain; acopla o domínio ao Riverpod;
  migração grande demais para o prazo.

### Opção C — Híbrido com fronteira rígida: GetIt em data/domain, Riverpod em presentation

- ✅ Prós: aproveita o `injection.dart` existente; domínio continua puro (sem Flutter/Riverpod);
  estado de UI reativo, descartável (`autoDispose`) e invalidável; migração incremental.
- ❌ Contras: duas ferramentas de DI convivendo; exige disciplina (e auditoria) para que
  widgets não chamem `getIt` diretamente.

## Decisão

**Escolhemos a Opção C.**

1. **GetIt** (`lib/core/di/injection.dart`) registra **apenas** `SupabaseClient`, DataSources,
   Repositories, UseCases e serviços de infraestrutura (`NotificationService`), todos como
   `LazySingleton`. É proibido registrar `ChangeNotifier`, controllers ou estado de UI.
2. **Riverpod** (`presentation/providers/`) concentra todo o estado de tela via `AsyncNotifier` /
   `Notifier`. **Somente Notifiers** chamam `getIt<UseCase>()`.
3. **Widgets** nunca chamam `getIt`. Pages e `*_tab.dart` são os únicos `ConsumerWidget`s
   (smart containers); cards, itens, gráficos e o design system são widgets puros.
4. Mutações sincronizam telas via `ref.invalidate`, centralizado em
   `lib/core/reactive/financeiro_sync_bridge.dart`.

## Consequências

- **Positivas:**
  - Logout invalida providers e elimina estado residual do usuário anterior.
  - Uma mutação atualiza automaticamente todas as telas dependentes.
  - Testes de widget usam `ProviderScope(overrides: [...])` sem tocar no GetIt global.
  - Domínio permanece testável com `mocktail` puro.
- **Negativas / Trade-offs aceitos:**
  - Duas bibliotecas de DI para aprender e manter.
  - O `financeiro_sync_bridge` precisa ser atualizado sempre que surgir um provider financeiro novo.
- **Ações decorrentes (dívida técnica identificada em 2026-11-09):**

  > ✅ **Quitada em 2026-11-09** (commit `1481824`, formatação separada em `6aa6906`). A lista
  > abaixo é mantida como registro histórico. Os padrões adotados na quitação estão no
  > [ADR-0002](0002-formularios-puros-com-page-e-sheet-consumer.md); a única exceção ao `getIt`
  > fora de notifiers é o bootstrap da rota inicial, em [ADR-0003](0003-auto-login-via-rota-inicial.md).

  - `getIt<>()` ainda é chamado diretamente em: `profile_page.dart`, `login_form.dart`,
    `register_form.dart`, `dashboard_page.dart`, `registrar_recebimento_page.dart`,
    `registrar_plantao_sheet.dart`, `registrar_recebimento_sheet.dart`, `tipo_servico_form.dart`
    e `shared/mixins/authenticated_user_mixin.dart`.
  - `setState` assíncrono (`_isLoading`/`_isSaving`/`_erro`) persiste em: `profile_page.dart`,
    `login_form.dart`, `definir_meta_sheet.dart`, `registrar_recebimento_page.dart`,
    `registrar_plantao_sheet.dart`, `registrar_recebimento_sheet.dart`, `tipo_servico_form.dart`,
    `ultimos_plantoes_section.dart`.
  - Widgets não-tab/não-sheet importando Riverpod: `add_categoria_form.dart`,
    `despesa_form_widget.dart`.

## Conformidade

- Checklist da **Lei 5** do `AGENTS.md` antes de concluir qualquer tarefa.
- Auditoria rápida via busca:
  ```bash
  # getIt fora de providers/di (deve listar apenas lib/main.dart — ver ADR-0003)
  grep -rln "getIt<" lib | grep -v "providers/\|core/di/"
  # setState assíncrono (deve retornar vazio)
  grep -rn "bool _is\(Loading\|Saving\)\|String? _erro" lib
  ```
- Code review rejeita PRs que registrem estado de UI no GetIt.

## Referências

- `AGENTS.md` (Leis 1–5)
- Commits da migração: `2b8ba1f`, `c2cc60f`, `38dd5dd`
- Riverpod: https://riverpod.dev
- GetIt: https://pub.dev/packages/get_it
