import 'package:flutter/foundation.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_por_tipo_usecase.dart';

sealed class PlantoesHistoricoState {
  const PlantoesHistoricoState();
}

class PlantoesHistoricoLoading extends PlantoesHistoricoState {
  const PlantoesHistoricoLoading();
}

class PlantoesHistoricoSuccess extends PlantoesHistoricoState {
  final List<Servico> todos;
  final List<Servico> filtrados;
  final StatusServico? filtroStatus;
  final String busca;

  const PlantoesHistoricoSuccess({
    required this.todos,
    required this.filtrados,
    required this.filtroStatus,
    required this.busca,
  });
}

class PlantoesHistoricoFailure extends PlantoesHistoricoState {
  final String message;
  const PlantoesHistoricoFailure(this.message);
}

class PlantoesHistoricoEmpty extends PlantoesHistoricoState {
  const PlantoesHistoricoEmpty();
}

class PlantoesHistoricoController extends ChangeNotifier {
  final BuscarServicosUseCase _buscarServicos;
  final BuscarPendentesPorTipoUseCase _buscarPendentesPorTipo;

  PlantoesHistoricoState _state = const PlantoesHistoricoLoading();
  PlantoesHistoricoState get state => _state;

  List<Servico> _todos = [];
  StatusServico? _filtroStatus;
  String _busca = '';

  PlantoesHistoricoController(
    this._buscarServicos,
    this._buscarPendentesPorTipo,
  );

  /// Reseta o estado do controller (deve ser chamado no logout)
  void reset() {
    _state = const PlantoesHistoricoLoading();
    _todos = [];
    _filtroStatus = null;
    _busca = '';
    notifyListeners();
  }

  Future<void> carregarServicos(
    String usuarioId, {
    String? tipoServicoId,
  }) async {
    _state = const PlantoesHistoricoLoading();
    notifyListeners();

    try {
      final data = tipoServicoId != null
          ? await _buscarPendentesPorTipo(usuarioId, tipoServicoId)
          : await _buscarServicos(usuarioId);
      _todos = data;
      _aplicarFiltros();
    } catch (e) {
      _state = PlantoesHistoricoFailure(
        'Erro ao carregar histórico: ${e.toString()}',
      );
      notifyListeners();
    }
  }

  void setFiltroStatus(StatusServico? status) {
    _filtroStatus = status;
    _aplicarFiltros();
  }

  void setBusca(String busca) {
    _busca = busca;
    _aplicarFiltros();
  }

  void _aplicarFiltros() {
    var filtrados = _todos;

    if (_filtroStatus != null) {
      filtrados = filtrados
          .where((s) => s.status == _filtroStatus)
          .toList();
    }

    final q = _busca.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtrados = filtrados.where((s) =>
        s.tipo.nome.toLowerCase().contains(q) ||
        (s.tipo.local?.toLowerCase().contains(q) ?? false)
      ).toList();
    }

    if (_todos.isEmpty) {
      _state = const PlantoesHistoricoEmpty();
    } else {
      _state = PlantoesHistoricoSuccess(
        todos: _todos,
        filtrados: filtrados,
        filtroStatus: _filtroStatus,
        busca: _busca,
      );
    }
    notifyListeners();
  }
}
