import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/services/notification_service.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/buscar_dashboard_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/salvar_meta_usecase.dart';

class FinanceiroDashboardUiState {
  final DashboardData data;
  final DateTime mesAtual;

  const FinanceiroDashboardUiState({
    required this.data,
    required this.mesAtual,
  });

  int get mes => mesAtual.month;
  int get ano => mesAtual.year;

  bool get podeAvancarMes {
    final now = DateTime.now();
    return !(mesAtual.year == now.year && mesAtual.month == now.month);
  }

  bool get semMovimentacao =>
      data.totalReceitas == 0 && data.totalDespesas == 0;
}

class FinanceiroDashboardNotifier
    extends AsyncNotifier<FinanceiroDashboardUiState> {
  BuscarDashboardUseCase get _buscarDashboard =>
      getIt<BuscarDashboardUseCase>();
  SalvarMetaUseCase get _salvarMetaUseCase => getIt<SalvarMetaUseCase>();
  GetUsuarioAtualUseCase get _getUsuarioAtual =>
      getIt<GetUsuarioAtualUseCase>();
  NotificationService get _notificationService => getIt<NotificationService>();

  late DateTime _mesAtual;
  bool _alertDispatched = false;
  bool _goalDispatched = false;

  @override
  Future<FinanceiroDashboardUiState> build() async {
    _mesAtual = DateTime(DateTime.now().year, DateTime.now().month, 1);
    _alertDispatched = false;
    _goalDispatched = false;
    return _carregarParaMes(_mesAtual);
  }

  Future<FinanceiroDashboardUiState> _carregarParaMes(DateTime mesAno) async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) {
      const dataVazia = DashboardData(
        totalReceitas: 0,
        totalDespesas: 0,
        despesasPorCategoria: [],
        receitasPorHospital: [],
      );
      return FinanceiroDashboardUiState(data: dataVazia, mesAtual: mesAno);
    }

    final data = await _buscarDashboard(usuario.id, mesAno.month, mesAno.year);
    _verificarNotificacoes(data);
    return FinanceiroDashboardUiState(data: data, mesAtual: mesAno);
  }

  void _verificarNotificacoes(DashboardData data) {
    final meta = data.meta;
    if (meta == null) return;

    final totalSpent = data.totalDespesas;
    final alertThreshold = meta.valorMeta * meta.percentualAlerta / 100;

    if (!_goalDispatched && totalSpent >= meta.valorMeta) {
      _goalDispatched = true;
      _alertDispatched = true;
      _notificationService.showGoalReachedNotification(meta.nome);
    } else if (!_alertDispatched && totalSpent >= alertThreshold) {
      _alertDispatched = true;
      _notificationService.showAlertNotification(
        meta.nome,
        meta.percentualAlerta,
      );
    }
  }

  Future<void> irParaMesAnterior() async {
    _alertDispatched = false;
    _goalDispatched = false;
    _mesAtual = DateTime(_mesAtual.year, _mesAtual.month - 1, 1);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregarParaMes(_mesAtual));
  }

  Future<void> irParaProximoMes() async {
    final current = state.hasValue ? state.value : null;
    if (current != null && !current.podeAvancarMes) return;
    _alertDispatched = false;
    _goalDispatched = false;
    _mesAtual = DateTime(_mesAtual.year, _mesAtual.month + 1, 1);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregarParaMes(_mesAtual));
  }

  Future<void> salvarMeta({
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) return;

    await _salvarMetaUseCase(
      usuarioId: usuario.id,
      mes: _mesAtual.month,
      ano: _mesAtual.year,
      valorMeta: valorMeta,
      percentualAlerta: percentualAlerta,
      nome: nome,
    );

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregarParaMes(_mesAtual));
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregarParaMes(_mesAtual));
  }
}

final financeiroDashboardProvider =
    AsyncNotifierProvider.autoDispose<
      FinanceiroDashboardNotifier,
      FinanceiroDashboardUiState
    >(FinanceiroDashboardNotifier.new);

final metaEconomiaProvider = Provider.autoDispose<MetaEconomia?>((ref) {
  final state = ref.watch(financeiroDashboardProvider);
  return state.hasValue ? state.value?.data.meta : null;
});

/// Salvar meta de economia. Delega ao dashboard (que recarrega) e expõe
/// loading/erro via AsyncValue para o sheet.
class MetaSaveNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> salvar({
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(financeiroDashboardProvider.notifier)
          .salvarMeta(
            valorMeta: valorMeta,
            percentualAlerta: percentualAlerta,
            nome: nome,
          ),
    );
  }
}

final metaSaveProvider =
    AsyncNotifierProvider.autoDispose<MetaSaveNotifier, void>(
      MetaSaveNotifier.new,
    );
