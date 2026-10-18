# Fin-Control — Padrão Arquitetural Oficial e Governança

> **Status:** OBRIGATÓRIO EM TODO O REPOSITÓRIO  
> **Escopo:** Todas as features atuais e futuras do Fin-Control (`plantoes`, `despesas`, `dashboard`, `financeiro_dashboard`, `relatorios`, `auth`, etc.).

---

## 1. Princípios Fundamentais da Arquitetura

O Fin-Control adota uma arquitetura em camadas combinando **Clean Architecture**, **GetIt** (para Injeção de Dependências de Domínio e Dados) e **Riverpod** (para Gerenciamento Reativo de Estado na Apresentação).

```
┌─────────────────────────────────────────────────────────────┐
│                    Camada Presentation                      │
│   ConsumerWidget / ConsumerStatefulWidget                   │
│   AsyncNotifierProvider / NotifierProvider (Riverpod)       │
└───────────────────────────┬─────────────────────────────────┘
                            │ getIt<UseCase>()
┌───────────────────────────▼─────────────────────────────────┐
│                      Camada Domain                          │
│   Entities & UseCases (Registrados como LazySingleton GetIt)│
└───────────────────────────┬─────────────────────────────────┘
                            │
┌───────────────────────────▼─────────────────────────────────┐
│                       Camada Data                           │
│   Repositories & DataSources (Registrados no GetIt)         │
│   SupabaseClient, LocalServices                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 2. Regra 1: Uso EXCLUSIVO do GetIt (`lib/core/di/injection.dart`)

1. O GetIt é restrito **exclusivamente** às camadas `data` e `domain`:
   - `SupabaseClient` e clientes externos
   - DataSources
   - Repositories (implementações e interfaces)
   - UseCases
   - Serviços de infraestrutura/core (`NotificationService`, etc.)
2. **É terminantemente proibido registrar `ChangeNotifier` ou `Controllers` de UI no GetIt.**
3. Controllers e gerenciadores de estado nunca devem ser Singletons globais no GetIt, pois isso gera estados fantasmas entre usuários, vazamento de memória e impede a reatividade declarativa.

---

## 3. Regra 2: Uso EXCLUSIVO do Riverpod na Camada Presentation

1. Todas as páginas, abas e widgets que consomem ou produzem dados assíncronos devem ser `ConsumerWidget` ou `ConsumerStatefulWidget`.
2. O gerenciamento de estado assíncrono deve ser implementado via:
   - `AsyncNotifier<T>` / `AutoDisposeAsyncNotifier<T>` com `AsyncNotifierProvider`
   - Ou `Notifier<State>` com `sealed class` para máquinas de estado complexas
3. Os Notifiers obtêm os UseCases necessários via `getIt<UseCase>()` na sua inicialização ou injeção.
4. Todo o app raiz (`main.dart`) deve estar envelopado com `ProviderScope`.

---

## 4. Regra 3: Proibição Absoluta de `setState` Assíncrono

1. **É proibido** declarar variáveis manuais de controle assíncrono na UI:
   - ❌ `bool _isLoading = false;`
   - ❌ `bool _isSaving = false;`
   - ❌ `String? _erro;`
   - ❌ `setState(() => _isLoading = true);` seguido de `await useCase()`
2. **Tratamento correto de estados assíncronos:**
   - No Notifier: usar `state = const AsyncValue.loading()` e `state = await AsyncValue.guard(() => ...)`
   - Na UI: renderizar via `.when(data: ..., loading: ..., error: ...)` ou switch pattern matching sobre `AsyncValue` / `sealed class` de estado.
3. **Exceção única para `setState`:**
   - Controle puramente efêmero e síncrono de UI local (ex: alternar visibilidade de senha `_obscurePassword`, foco em campo de texto, abas do TabController).

---

## 5. Regra 4: Sincronia Reativa entre Telas (`ref.invalidate`)

1. Toda mutação de dados (criar, editar, excluir ou atualizar status de plantão, despesa, serviço ou categoria) deve invalidar os providers dependentes:
   ```dart
   // Exemplo ao registrar recebimento ou salvar plantão:
   ref.invalidate(plantoesPendentesProvider);
   ref.invalidate(resumoHomeProvider);
   ref.invalidate(divergenciasProvider);
   ref.invalidate(financeiroDashboardProvider);
   ```
2. É proibido chamar métodos manuais do tipo `controller.reset()` ou `controller.notificarAtualizacao()` obtidos via `getIt`. A sincronia é automática via reatividade do Riverpod.
3. No logout do usuário, invalida-se os providers da sessão do usuário sem necessidade de classes acopladas como `SessionManager` manipulando singletons.

---

## 6. Regra 5: Padrão de Testes e Contratos de UI

A cada refatoração ou nova feature, devem ser garantidos testes de widget cobrindo os 4 estados contratuais:
1. **Loading:** Exibição de skeleton / indicador de progresso sem travar a árvore.
2. **Data (Success):** Renderização correta dos itens e totais calculados.
3. **Empty:** Exibição do componente padronizado `ClinicalEmptyState` quando a lista for vazia.
4. **Error:** Exibição da mensagem de erro e botão de tentativa (`retry`), sem loop infinito ou tela branca.
