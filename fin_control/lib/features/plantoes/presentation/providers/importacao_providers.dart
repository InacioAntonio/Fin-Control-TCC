import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/services/leitor_planilha.dart';
import 'package:fin_control/features/plantoes/domain/usecases/importacao_usecases.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Etapas da importação. `loading` (lendo o arquivo) e `error` (arquivo
/// inválido) vêm do `AsyncValue`.
sealed class EstadoImportacao {
  const EstadoImportacao();
}

/// Etapa 0: nada escolhido.
final class ImportacaoOciosa extends EstadoImportacao {
  const ImportacaoOciosa();
}

/// Etapa 2: revisão (dry-run). [gravando] e [erroGravacao] cobrem a etapa 3
/// sem perder a prévia (spec, seção 9, itens 3 e 5).
final class ImportacaoEmRevisao extends EstadoImportacao {
  final PreviaImportacao previa;
  final Set<int> duplicadasIncluidas;
  final bool gravando;
  final Object? erroGravacao;

  const ImportacaoEmRevisao(
    this.previa, {
    this.duplicadasIncluidas = const {},
    this.gravando = false,
    this.erroGravacao,
  });

  SelecaoImportacao get selecao => previa.selecionar(duplicadasIncluidas);

  ImportacaoEmRevisao copyWith({
    Set<int>? duplicadasIncluidas,
    bool? gravando,
    Object? erroGravacao,
  }) => ImportacaoEmRevisao(
    previa,
    duplicadasIncluidas: duplicadasIncluidas ?? this.duplicadasIncluidas,
    gravando: gravando ?? this.gravando,
    erroGravacao: erroGravacao,
  );
}

/// Gravado: a página volta ao Histórico com o aviso (RF-07).
final class ImportacaoConcluida extends EstadoImportacao {
  final ResultadoImportacao resultado;
  const ImportacaoConcluida(this.resultado);
}

class ImportacaoNotifier extends AsyncNotifier<EstadoImportacao> {
  @override
  Future<EstadoImportacao> build() async => const ImportacaoOciosa();

  /// Etapa 1: escolhe o arquivo e monta a prévia. Fechar o seletor sem
  /// escolher mantém a tela como estava.
  Future<void> escolherPlanilha() async {
    final ArquivoPlanilha? arquivo;
    try {
      arquivo = await getIt<ISeletorPlanilha>().escolher();
    } catch (e, s) {
      state = AsyncError(e, s);
      return;
    }
    if (arquivo == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final usuarioId = await _usuarioId();
      final previa = await getIt<PrepararImportacaoUseCase>()(
        usuarioId: usuarioId,
        arquivo: arquivo!,
      );
      return ImportacaoEmRevisao(previa);
    });
  }

  /// RF-04: marca/desmarca uma linha duplicada para entrar mesmo assim.
  void alternarDuplicada(int numero) {
    final atual = state.value;
    if (atual is! ImportacaoEmRevisao || atual.gravando) return;
    final incluidas = {...atual.duplicadasIncluidas};
    if (!incluidas.remove(numero)) incluidas.add(numero);
    state = AsyncData(atual.copyWith(duplicadasIncluidas: incluidas));
  }

  /// Etapa 3: grava em lote. Se falhar, a prévia continua com o erro.
  Future<void> confirmar() async {
    final atual = state.value;
    if (atual is! ImportacaoEmRevisao ||
        atual.gravando ||
        atual.selecao.quantidade == 0) {
      return;
    }
    state = AsyncData(atual.copyWith(gravando: true));
    try {
      final resultado = await getIt<ConfirmarImportacaoUseCase>()(
        usuarioId: await _usuarioId(),
        previa: atual.previa,
        duplicadasIncluidas: atual.duplicadasIncluidas,
      );
      state = AsyncData(ImportacaoConcluida(resultado));
    } catch (e) {
      state = AsyncData(atual.copyWith(gravando: false, erroGravacao: e));
    }
  }

  Future<String> _usuarioId() async {
    final usuario = await getIt<GetUsuarioAtualUseCase>()();
    if (usuario == null) throw StateError('Usuário não autenticado.');
    return usuario.id;
  }
}

final importacaoProvider =
    AsyncNotifierProvider.autoDispose<ImportacaoNotifier, EstadoImportacao>(
      ImportacaoNotifier.new,
    );

/// "Baixar planilha modelo". `data(null)` = ocioso.
class ModeloPlanilhaNotifier extends AsyncNotifier<bool?> {
  @override
  Future<bool?> build() async => null;

  Future<void> compartilhar() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => getIt<CompartilharModeloUseCase>()());
  }
}

final modeloPlanilhaProvider =
    AsyncNotifierProvider.autoDispose<ModeloPlanilhaNotifier, bool?>(
      ModeloPlanilhaNotifier.new,
    );
