import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';
import 'package:fin_control/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart';

class ResumoHomeNotifier extends AsyncNotifier<ResumoFinanceiroEntity> {
  ObterResumoFinanceiroUseCase get _obterResumo =>
      getIt<ObterResumoFinanceiroUseCase>();
  GetUsuarioAtualUseCase get _getUsuarioAtual =>
      getIt<GetUsuarioAtualUseCase>();

  @override
  Future<ResumoFinanceiroEntity> build() async {
    return _carregar();
  }

  Future<ResumoFinanceiroEntity> _carregar() async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) {
      return const ResumoFinanceiroEntity.empty();
    }
    return _obterResumo(usuario.id);
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregar());
  }
}

final resumoHomeProvider =
    AsyncNotifierProvider.autoDispose<
      ResumoHomeNotifier,
      ResumoFinanceiroEntity
    >(ResumoHomeNotifier.new);
