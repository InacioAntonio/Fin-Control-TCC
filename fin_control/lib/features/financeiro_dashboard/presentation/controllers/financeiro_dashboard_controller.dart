import 'package:flutter/foundation.dart';
import 'package:fin_control/core/services/notification_service.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/buscar_dashboard_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/salvar_meta_usecase.dart';

sealed class FinanceiroDashboardState {
  const FinanceiroDashboardState();
}

class FinanceiroDashboardLoading extends FinanceiroDashboardState {
  const FinanceiroDashboardLoading();
}

class FinanceiroDashboardSuccess extends FinanceiroDashboardState {
  final DashboardData data;
  final int mes;
  final int ano;

  const FinanceiroDashboardSuccess({
    required this.data,
    required this.mes,
    required this.ano,
  });
}

class FinanceiroDashboardEmpty extends FinanceiroDashboardState {
  final int mes;
  final int ano;

  const FinanceiroDashboardEmpty({required this.mes, required this.ano});
}

class FinanceiroDashboardFailure extends FinanceiroDashboardState {
  final String message;

  const FinanceiroDashboardFailure(this.message);
}

class FinanceiroDashboardController extends ChangeNotifier {
  final BuscarDashboardUseCase _buscarDashboard;
  final SalvarMetaUseCase _salvarMeta;
  final NotificationService _notificationService;

  FinanceiroDashboardState _state = const FinanceiroDashboardLoading();
  FinanceiroDashboardState get state => _state;

  late DateTime _mesAtual;
  String? _usuarioId;

  bool _alertDispatched = false;
  bool _goalDispatched = false;

  FinanceiroDashboardController(
    this._buscarDashboard,
    this._salvarMeta,
    this._notificationService,
  ) {
    _mesAtual = DateTime(DateTime.now().year, DateTime.now().month, 1);
  }

  int get mes => _mesAtual.month;
  int get ano => _mesAtual.year;

  bool get podeAvancarMes {
    final limite = DateTime(DateTime.now().year, DateTime.now().month + 1);
    return _mesAtual.isBefore(limite);
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool get hasUser => _usuarioId != null;

  /// Reseta o estado do controller (deve ser chamado no logout)
  void reset() {
    _state = const FinanceiroDashboardLoading();
    _usuarioId = null;
    _isLoading = false;
    _mesAtual = DateTime(DateTime.now().year, DateTime.now().month, 1);
    _resetNotificationFlags();
    notifyListeners();
  }

  void resetParaMesAtual() {
    _mesAtual = DateTime(DateTime.now().year, DateTime.now().month, 1);
  }

  void _resetNotificationFlags() {
    _alertDispatched = false;
    _goalDispatched = false;
  }

  Future<void> carregarDashboard(String usuarioId) async {
    if (_isLoading) return;
    _isLoading = true;
    _usuarioId = usuarioId;
    _state = const FinanceiroDashboardLoading();
    notifyListeners();

    try {
      final data = await _buscarDashboard(
        usuarioId,
        _mesAtual.month,
        _mesAtual.year,
      );
      final semDados =
          data.totalReceitas == 0 &&
          data.totalDespesas == 0 &&
          data.meta == null;
      _state = semDados
          ? FinanceiroDashboardEmpty(mes: _mesAtual.month, ano: _mesAtual.year)
          : FinanceiroDashboardSuccess(
              data: data,
              mes: _mesAtual.month,
              ano: _mesAtual.year,
            );
      _verificarNotificacoes(data);
    } catch (e) {
      _state = FinanceiroDashboardFailure('Erro ao carregar dados: $e');
    }

    _isLoading = false;
    notifyListeners();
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
    if (_isLoading) return;
    _resetNotificationFlags();
    _mesAtual = DateTime(_mesAtual.year, _mesAtual.month - 1, 1);
    if (_usuarioId != null) await carregarDashboard(_usuarioId!);
  }

  Future<void> irParaProximoMes() async {
    if (_isLoading || !podeAvancarMes) return;
    _resetNotificationFlags();
    _mesAtual = DateTime(_mesAtual.year, _mesAtual.month + 1, 1);
    if (_usuarioId != null) await carregarDashboard(_usuarioId!);
  }

  Future<void> salvarMeta({
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) async {
    if (_usuarioId == null) return;
    await _salvarMeta(
      usuarioId: _usuarioId!,
      mes: _mesAtual.month,
      ano: _mesAtual.year,
      valorMeta: valorMeta,
      percentualAlerta: percentualAlerta,
      nome: nome,
    );
    await carregarDashboard(_usuarioId!);
  }

  void notificarNovaDespesa() {
    if (_usuarioId != null && !_isLoading) {
      carregarDashboard(_usuarioId!);
    }
  }

  void notificarAtualizacao() {
    if (_usuarioId != null && !_isLoading) {
      carregarDashboard(_usuarioId!);
    }
  }
}
