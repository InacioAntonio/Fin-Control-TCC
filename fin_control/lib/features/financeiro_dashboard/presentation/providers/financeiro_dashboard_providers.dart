import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/services/notification_service.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/buscar_dashboard_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/excluir_meta_usecase.dart';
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
  ExcluirMetaUseCase get _excluirMetaUseCase => getIt<ExcluirMetaUseCase>();
  GetUsuarioAtualUseCase get _getUsuarioAtual =>
      getIt<GetUsuarioAtualUseCase>();
  NotificationService get _notificationService => getIt<NotificationService>();

  late DateTime _mesAtual;
  // Ids das metas já notificadas neste mês (cada meta notifica uma vez).
  final Set<String> _alertasEnviados = {};
  final Set<String> _atingidasEnviadas = {};

  @override
  Future<FinanceiroDashboardUiState> build() async {
    _mesAtual = DateTime(DateTime.now().year, DateTime.now().month, 1);
    _resetarNotificacoes();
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

  void _resetarNotificacoes() {
    _alertasEnviados.clear();
    _atingidasEnviadas.clear();
  }

  void _verificarNotificacoes(DashboardData data) {
    // A meta é de economia: progresso, alerta e notificação usam o mesmo saldo
    // (recebido − despesas) exibido nas telas (ADR-0005).
    final economia = data.saldo;

    for (final meta in data.metas) {
      final alertThreshold = meta.valorMeta * meta.percentualAlerta / 100;

      if (!_atingidasEnviadas.contains(meta.id) &&
          economia >= meta.valorMeta) {
        _atingidasEnviadas.add(meta.id);
        _alertasEnviados.add(meta.id);
        _notificationService.showGoalReachedNotification(meta.nome);
      } else if (!_alertasEnviados.contains(meta.id) &&
          economia >= alertThreshold) {
        _alertasEnviados.add(meta.id);
        _notificationService.showAlertNotification(
          meta.nome,
          meta.percentualAlerta,
        );
      }
    }
  }

  Future<void> irParaMesAnterior() async {
    _resetarNotificacoes();
    _mesAtual = DateTime(_mesAtual.year, _mesAtual.month - 1, 1);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregarParaMes(_mesAtual));
  }

  Future<void> irParaProximoMes() async {
    final current = state.hasValue ? state.value : null;
    if (current != null && !current.podeAvancarMes) return;
    _resetarNotificacoes();
    _mesAtual = DateTime(_mesAtual.year, _mesAtual.month + 1, 1);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregarParaMes(_mesAtual));
  }

  Future<void> salvarMeta({
    String? id,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) return;

    await _salvarMetaUseCase(
      id: id,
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

  Future<void> excluirMeta(String id) async {
    await _excluirMetaUseCase(id);
    _atingidasEnviadas.remove(id);
    _alertasEnviados.remove(id);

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

final metasEconomiaProvider = Provider.autoDispose<List<MetaEconomia>>((ref) {
  final state = ref.watch(financeiroDashboardProvider);
  return state.hasValue ? state.value!.data.metas : const [];
});

/// Salvar meta de economia. Delega ao dashboard (que recarrega) e expõe
/// loading/erro via AsyncValue para o sheet.
class MetaSaveNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> salvar({
    String? id,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(financeiroDashboardProvider.notifier)
          .salvarMeta(
            id: id,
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

/// Excluir meta de economia. Delega ao dashboard (que recarrega) e expõe
/// loading/erro via AsyncValue para a página.
class MetaDeleteNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> excluir(String id) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(financeiroDashboardProvider.notifier).excluirMeta(id),
    );
  }
}

final metaDeleteProvider =
    AsyncNotifierProvider.autoDispose<MetaDeleteNotifier, void>(
      MetaDeleteNotifier.new,
    );
