import 'package:flutter/foundation.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_despesas_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_plantoes_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/comparativo_mensal_entity.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_despesas_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_plantoes_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/comparar_meses_usecase.dart';

sealed class RelatoriosState {
  const RelatoriosState();
}

class RelatoriosStateLoading extends RelatoriosState {
  const RelatoriosStateLoading();
}

class RelatoriosStateSuccess extends RelatoriosState {
  final RelatorioDespesasEntity? relatorioDespesas;
  final RelatorioPlantoesEntity? relatorioPlantoes;
  final ComparativoMensalEntity? comparativo;

  const RelatoriosStateSuccess({
    this.relatorioDespesas,
    this.relatorioPlantoes,
    this.comparativo,
  });
}

class RelatoriosStateFailure extends RelatoriosState {
  final String message;

  const RelatoriosStateFailure(this.message);
}

class RelatoriosController extends ChangeNotifier {
  final GerarRelatorioDespesasUseCase _gerarRelatorioDespesas;
  final GerarRelatorioPlantoesUseCase _gerarRelatorioPlantoes;
  final CompararMesesUseCase _compararMeses;
  final Set<VoidCallback> _registeredListeners = {};

  RelatoriosState _state = const RelatoriosStateLoading();
  RelatoriosState get state => _state;

  /// ID do usuário cujos dados estão carregados no estado atual
  String? _usuarioIdAtual;
  String? get usuarioIdAtual => _usuarioIdAtual;

  DateTime _mesSelecionado = DateTime.now();
  DateTime get mesSelecionado => _mesSelecionado;

  RelatoriosController({
    required GerarRelatorioDespesasUseCase gerarRelatorioDespesas,
    required GerarRelatorioPlantoesUseCase gerarRelatorioPlantoes,
    required CompararMesesUseCase compararMeses,
  }) : _gerarRelatorioDespesas = gerarRelatorioDespesas,
       _gerarRelatorioPlantoes = gerarRelatorioPlantoes,
       _compararMeses = compararMeses;

  /// Reseta o estado do controller (deve ser chamado no logout)
  void reset() {
    _state = const RelatoriosStateLoading();
    _usuarioIdAtual = null;
    _mesSelecionado = DateTime.now();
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

  void selecionarMes(DateTime mes) {
    _mesSelecionado = mes;
    notifyListeners();
  }

  Future<void> carregarRelatorios(String usuarioId) async {
    _state = const RelatoriosStateLoading();
    _usuarioIdAtual = usuarioId;
    notifyListeners();

    try {
      final relatorioDespesas = await _gerarRelatorioDespesas(
        usuarioId,
        mes: _mesSelecionado,
      );
      final relatorioPlantoes = await _gerarRelatorioPlantoes(
        usuarioId,
        mes: _mesSelecionado,
      );
      final comparativo = await _compararMeses(usuarioId, quantidadeMeses: 6);

      _state = RelatoriosStateSuccess(
        relatorioDespesas: relatorioDespesas,
        relatorioPlantoes: relatorioPlantoes,
        comparativo: comparativo,
      );
    } catch (e) {
      _state = RelatoriosStateFailure(
        'Erro ao carregar relatórios: ${e.toString()}',
      );
    }

    notifyListeners();
  }
}
