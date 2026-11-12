# Plan: Aviso de plantão possivelmente duplicado

> **Spec:** [`docs/specs/2026-11-11-aviso-plantao-duplicado.md`](../specs/2026-11-11-aviso-plantao-duplicado.md) (Aprovada)
> **Branch:** `feat/aviso-plantao-duplicado` (a partir de `teste-fases-1`)
> **Status:** Pronto para executar
> **Migration:** nenhuma

---

## Princípios desta entrega

- **Nenhum widget novo.** O modal é uma variante (`warning`) do `ConfirmationModal` que já existe, no padrão de modal do Stitch.
- **A regra mora no domínio** (`RegistrarPlantaoUseCase`), não na tela, para a futura importação de planilhas reaproveitar.
- **LEI 1:** o formulário continua puro e só a casca `RegistrarPlantaoSheet` usa `ref`. **LEI 3:** nada de `_isSaving`/`_duplicado` no `State`; o "achou semelhante" vem do estado do Notifier.
- **Testes primeiro** em cada passo; `dart analyze` com 0 issues e testes passando antes de cada commit.

## Passos

### 1. Modal de alerta (variante do componente existente)
**Arquivo:** `lib/shared/widgets/molecules/confirmation_modal.dart`
- Nova factory `ConfirmationModal.warning({title, description, confirmText, onConfirm, onCancel})`:
  - ícone `Icons.warning_amber_rounded`;
  - `iconBackgroundColor: AppColors.tertiaryContainer`, `iconColor: AppColors.tertiary`;
  - `confirmButtonColor: AppColors.tertiary`, `confirmTextColor: AppColors.onTertiary`.
- Nova extensão `showWarningConfirmation({title, description, confirmText})`, retornando `Future<bool>` como `showConfirmation`.
- **Teste:** `test/shared/widgets/molecules/confirmation_modal_warning_test.dart`, que verifica o ícone de alerta, que "Cancelar" retorna `false` e que confirmar retorna `true`.
- **Commit:** `feat(ui): variante de alerta do ConfirmationModal`

### 2. Repositório: buscar plantões semelhantes
**Arquivos:** `i_servico_repository.dart`, `servico_repository_impl.dart`
- Contrato: `Future<List<Servico>> buscarSemelhantes({required String usuarioId, required String tipoServicoId, required DateTime data})`.
- Implementação: o mesmo `select` com join que `buscarPorUsuario` já usa, mais `.eq('usuario_id')`, `.eq('tipo_servico_id')`, `.eq('data', yyyy-MM-dd)` e `.neq('status', 'CANCELADO')`. Reaproveitar o helper de status/modelo existente (`ServicoModel.statusToDb`).
- Os mocks de teste (`Mock implements IServicoRepository`) não quebram, porque o mocktail cobre métodos novos.
- **Validação:** consultar o banco de teste via MCP e conferir que o caso do consultório em 22/05 retorna os 2 registros.

### 3. Domínio: resultado do cadastro + regra
**Arquivos:** novo `plantoes/domain/entities/resultado_registro_plantao.dart`; `registrar_plantao_usecase.dart`
- `sealed class ResultadoRegistroPlantao` com `PlantaoRegistrado` e `PlantaoSemelhanteEncontrado(List<Servico> semelhantes)`.
- `RegistrarPlantaoUseCase.call(..., bool confirmarSemelhante = false)`:
  1. Se `!confirmarSemelhante`, chama `buscarSemelhantes`; se a lista não estiver vazia, retorna `PlantaoSemelhanteEncontrado` **sem gravar**.
  2. Senão, grava como hoje e retorna `PlantaoRegistrado`.
- **Testes** (em `registrar_plantao_usecase_test.dart`):
  - sem semelhante → `registrar` chamado e retorno `PlantaoRegistrado`;
  - com semelhante → `registrar` **nunca** chamado e retorno `PlantaoSemelhanteEncontrado`;
  - `confirmarSemelhante: true` → `buscarSemelhantes` **nunca** chamado e grava.
- **Commit:** `feat(plantoes): regra de plantão semelhante no cadastro`

### 4. Notifier
**Arquivo:** `plantoes_providers.dart` (`RegistrarPlantaoNotifier`)
- Vira `AsyncNotifier<ResultadoRegistroPlantao?>` (`build` retorna `null`).
- `registrar(..., {bool confirmarSemelhante = false})` repassa o parâmetro ao UseCase.
- `notificarMutacaoFinanceiraRef(ref)` **só** quando o resultado for `PlantaoRegistrado`.
- **Teste:** com `ProviderContainer` e o UseCase mockado no GetIt, verificar que `PlantaoSemelhanteEncontrado` não invalida os providers financeiros.

### 5. Casca do formulário
**Arquivo:** `registrar_plantao_sheet.dart`
- Guardar os argumentos da última chamada a `registrar` num record local (não é estado de carregamento, então não fere a LEI 3), para reenviar com `confirmarSemelhante: true`.
- O `ref.listen(registrarPlantaoProvider, ...)` trata, num `switch`:
  - `AsyncError` → snackbar `mensagemAmigavel` (como hoje);
  - `AsyncData(value: PlantaoRegistrado())` vindo de loading → `onSalvo`, `pop` e snackbar de sucesso (como hoje);
  - `AsyncData(value: PlantaoSemelhanteEncontrado(:final semelhantes))` → `showWarningConfirmation` com o texto da seção 9 da spec; se confirmar, chama `registrar(..., confirmarSemelhante: true)`; se cancelar, não faz nada (o formulário segue aberto e preenchido).
- Texto do modal: até 3 itens "• 1h · R$ 150,00 · Pago" e depois "e mais N". Moeda via `NumberFormat` pt_BR, status via `StatusServicoExtension.label`, data `dd/MM/yyyy`.
- **Testes** (em `registrar_plantao_sheet_test.dart`):
  - semelhante → o modal aparece com o título "Plantão parecido já cadastrado";
  - "Cancelar" → o modal fecha, o formulário continua e `registrar` foi chamado 1 vez;
  - "Cadastrar mesmo assim" → `registrar` é chamado de novo com `confirmarSemelhante: true`, o formulário fecha e aparece o snackbar de sucesso;
  - erro → snackbar e formulário aberto.
- **Commit:** `feat(plantoes): modal de aviso ao cadastrar plantão parecido`

### 6. Fechamento
- Auditoria da LEI 5: nenhum `flutter_riverpod`/`get_it` em `shared/widgets` ou em cards; nenhum `_isLoading` com `setState`.
- `dart analyze` → 0 issues.
- `flutter test`, rodando arquivo por arquivo nas pastas `plantoes`, `shared` e `dashboard` (por causa do crash conhecido do `flutter_tester`).
- **Teste manual no emulador:** cadastrar um plantão repetido no consultório e validar o modal âmbar, o Cancelar e o Confirmar.
- Spec → status **Implementada**, com histórico atualizado.
- Merge em `teste-fases-1` só com tudo verde.

## Arquivos tocados

| Arquivo | Tipo |
| :-- | :-- |
| `lib/shared/widgets/molecules/confirmation_modal.dart` | alterado (factory + extensão) |
| `lib/features/plantoes/domain/repositories/i_servico_repository.dart` | alterado |
| `lib/features/plantoes/data/repositories/servico_repository_impl.dart` | alterado |
| `lib/features/plantoes/domain/entities/resultado_registro_plantao.dart` | **novo** (entidade de domínio, não é widget) |
| `lib/features/plantoes/domain/usecases/registrar_plantao_usecase.dart` | alterado |
| `lib/features/plantoes/presentation/providers/plantoes_providers.dart` | alterado |
| `lib/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart` | alterado |
| testes correspondentes | alterados + 1 novo (modal) |

## Riscos

| Risco | Mitigação |
| :-- | :-- |
| Mudar o tipo do `registrarPlantaoProvider` (`void` → resultado) quebrar quem escuta | Hoje só o `RegistrarPlantaoSheet` escuta (conferir com grep no passo 4) |
| Duplo toque em "Cadastrar mesmo assim" gravar duas vezes | O botão do modal fecha o dialog no primeiro toque, e o Salvar fica desabilitado durante o loading |
| A cor âmbar (`tertiary`, laranja-escuro) não parecer "amarelo" | Se você quiser um amarelo mais vivo, criar o token `AppColors.warning` no tema, sem widget novo (decidir antes do passo 1) |
