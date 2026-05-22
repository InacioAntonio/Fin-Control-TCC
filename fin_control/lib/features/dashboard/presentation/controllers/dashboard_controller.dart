import 'package:flutter/foundation.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';
import 'package:fin_control/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart';

sealed class DashboardState {
  const DashboardState();
}

class DashboardStateLoading extends DashboardState {
  const DashboardStateLoading();
}

class DashboardStateSuccess extends DashboardState {
  final ResumoFinanceiroEntity resumo;

  const DashboardStateSuccess(this.resumo);
}

class DashboardStateFailure extends DashboardState {
  final String message;

  const DashboardStateFailure(this.message);
}

class DashboardStateEmpty extends DashboardState {
  const DashboardStateEmpty();
}

class DashboardController extends ChangeNotifier {
  final ObterResumoFinanceiroUseCase _obterResumo;
  final Set<VoidCallback> _registeredListeners = {};

  DashboardState _state = const DashboardStateLoading();
  DashboardState get state => _state;

  /// ID do usuário cujos dados estão carregados no estado atual
  String? _usuarioIdAtual;
  String? get usuarioIdAtual => _usuarioIdAtual;

  DashboardController(this._obterResumo);

  /// Reseta o estado do controller (deve ser chamado no logout)
  void reset() {
    _state = const DashboardStateLoading();
    _usuarioIdAtual = null;
    notifyListeners();
  }

  /// Verifica se os dados pertencem ao usuário informado
  bool dadosPertencem(String usuarioId) => _usuarioIdAtual == usuarioId;

  /// Adiciona listener apenas se ainda não estiver registrado (evita duplicatas)
  void addUniqueListener(VoidCallback listener) {
    if (!_registeredListeners.contains(listener)) {
      _registeredListeners.add(listener);
      addListener(listener);
    }
  }

  /// Remove listener e limpa do registro
  void removeUniqueListener(VoidCallback listener) {
    _registeredListeners.remove(listener);
    removeListener(listener);
  }

  Future<void> carregarResumo(String usuarioId) async {
    _state = const DashboardStateLoading();
    _usuarioIdAtual = usuarioId;
    notifyListeners();

    try {
      final resumo = await _obterResumo(usuarioId);

      if (resumo.quantidadeDespesas == 0 && resumo.quantidadePlantoes == 0) {
        _state = const DashboardStateEmpty();
      } else {
        _state = DashboardStateSuccess(resumo);
      }
    } catch (e) {
      _state = DashboardStateFailure(
        'Erro ao carregar resumo: ${e.toString()}',
      );
    }

    notifyListeners();
  }
}
