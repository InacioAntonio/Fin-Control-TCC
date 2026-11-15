import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/usecases/exportar_relatorio_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Exportação do arquivo. `data(null)` = ocioso ou compartilhar fechado sem
/// escolher; `data(arquivo)` = enviado;
/// `loading` e `error` vêm do `AsyncValue.guard`.
class ExportarRelatorioNotifier extends AsyncNotifier<ArquivoExportado?> {
  @override
  Future<ArquivoExportado?> build() async => null;

  Future<void> exportar(FiltroExportacao filtro) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final usuario = await getIt<GetUsuarioAtualUseCase>()();
      if (usuario == null) throw StateError('Usuário não autenticado.');
      return getIt<ExportarRelatorioUseCase>()(
        usuarioId: usuario.id,
        filtro: filtro,
      );
    });
  }
}

final exportarRelatorioProvider =
    AsyncNotifierProvider.autoDispose<
      ExportarRelatorioNotifier,
      ArquivoExportado?
    >(ExportarRelatorioNotifier.new);
