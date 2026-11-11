import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/relatorios/domain/entities/comparativo_mensal_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_despesas_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_plantoes_entity.dart';
import 'package:fin_control/features/relatorios/domain/usecases/comparar_meses_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_despesas_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_plantoes_usecase.dart';

class RelatoriosUiState {
  final RelatorioDespesasEntity relatorioDespesas;
  final RelatorioPlantoesEntity relatorioPlantoes;
  final ComparativoMensalEntity? comparativo;
  final DateTime mesSelecionado;

  const RelatoriosUiState({
    required this.relatorioDespesas,
    required this.relatorioPlantoes,
    this.comparativo,
    required this.mesSelecionado,
  });

  bool get isEmpty =>
      relatorioDespesas.quantidade == 0 && relatorioPlantoes.quantidade == 0;

  /// Saldo do mês pela regra única (ADR-0005), calculada no domínio.
  double get saldo => ResultadoMensal.saldoDe(
    recebido: relatorioPlantoes.totalRecebido,
    despesas: relatorioDespesas.total,
  );
}

class RelatoriosNotifier extends AsyncNotifier<RelatoriosUiState> {
  GerarRelatorioDespesasUseCase get _gerarRelatorioDespesas =>
      getIt<GerarRelatorioDespesasUseCase>();
  GerarRelatorioPlantoesUseCase get _gerarRelatorioPlantoes =>
      getIt<GerarRelatorioPlantoesUseCase>();
  CompararMesesUseCase get _compararMeses => getIt<CompararMesesUseCase>();
  GetUsuarioAtualUseCase get _getUsuarioAtual =>
      getIt<GetUsuarioAtualUseCase>();

  late DateTime _mesSelecionado;

  DateTime get mesSelecionado => _mesSelecionado;

  @override
  Future<RelatoriosUiState> build() async {
    _mesSelecionado = DateTime(DateTime.now().year, DateTime.now().month, 1);
    return _carregarParaMes(_mesSelecionado);
  }

  Future<RelatoriosUiState> _carregarParaMes(DateTime mes) async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) {
      throw Exception('Usuário não autenticado.');
    }

    final results = await Future.wait([
      _gerarRelatorioDespesas(usuario.id, mes: mes),
      _gerarRelatorioPlantoes(usuario.id, mes: mes),
      _compararMeses(usuario.id, quantidadeMeses: 6),
    ]);

    return RelatoriosUiState(
      relatorioDespesas: results[0] as RelatorioDespesasEntity,
      relatorioPlantoes: results[1] as RelatorioPlantoesEntity,
      comparativo: results[2] as ComparativoMensalEntity,
      mesSelecionado: mes,
    );
  }

  Future<void> selecionarMes(DateTime mes) async {
    _mesSelecionado = DateTime(mes.year, mes.month, 1);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregarParaMes(_mesSelecionado));
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregarParaMes(_mesSelecionado));
  }
}

final relatoriosProvider =
    AsyncNotifierProvider.autoDispose<RelatoriosNotifier, RelatoriosUiState>(
      RelatoriosNotifier.new,
    );
