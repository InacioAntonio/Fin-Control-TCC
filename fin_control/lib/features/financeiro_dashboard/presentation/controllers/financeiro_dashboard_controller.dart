import 'package:flutter/foundation.dart';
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

  FinanceiroDashboardState _state = const FinanceiroDashboardLoading();
  FinanceiroDashboardState get state => _state;

  late DateTime _mesAtual;
  String? _usuarioId;

  FinanceiroDashboardController(this._buscarDashboard, this._salvarMeta) {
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

  void resetParaMesAtual() {
    _mesAtual = DateTime(DateTime.now().year, DateTime.now().month, 1);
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
    } catch (e) {
      _state = FinanceiroDashboardFailure('Erro ao carregar dados: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> irParaMesAnterior() async {
    if (_isLoading) return;
    _mesAtual = DateTime(_mesAtual.year, _mesAtual.month - 1, 1);
    if (_usuarioId != null) await carregarDashboard(_usuarioId!);
  }

  Future<void> irParaProximoMes() async {
    if (_isLoading || !podeAvancarMes) return;
    _mesAtual = DateTime(_mesAtual.year, _mesAtual.month + 1, 1);
    if (_usuarioId != null) await carregarDashboard(_usuarioId!);
  }

  Future<void> salvarMeta({
    required double valorMeta,
    required int percentualAlerta,
  }) async {
    if (_usuarioId == null) return;
    await _salvarMeta(
      usuarioId: _usuarioId!,
      mes: _mesAtual.month,
      ano: _mesAtual.year,
      valorMeta: valorMeta,
      percentualAlerta: percentualAlerta,
    );
    await carregarDashboard(_usuarioId!);
  }
}
