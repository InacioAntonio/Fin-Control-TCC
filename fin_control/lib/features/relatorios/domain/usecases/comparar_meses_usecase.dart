import 'package:fin_control/features/relatorios/domain/entities/comparativo_mensal_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_despesas_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_plantoes_entity.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_despesas_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_plantoes_usecase.dart';

class CompararMesesUseCase {
  final GerarRelatorioDespesasUseCase _gerarRelatorioDespesas;
  final GerarRelatorioPlantoesUseCase _gerarRelatorioPlantoes;

  CompararMesesUseCase({
    required GerarRelatorioDespesasUseCase gerarRelatorioDespesas,
    required GerarRelatorioPlantoesUseCase gerarRelatorioPlantoes,
  }) : _gerarRelatorioDespesas = gerarRelatorioDespesas,
       _gerarRelatorioPlantoes = gerarRelatorioPlantoes;

  Future<ComparativoMensalEntity> call(
    String usuarioId, {
    int quantidadeMeses = 6,
  }) async {
    final meses = <MesComparativo>[];
    final hoje = DateTime.now();

    for (int i = quantidadeMeses - 1; i >= 0; i--) {
      final mes = DateTime(hoje.year, hoje.month - i, 1);
      // Executa queries em paralelo para cada mês
      final results = await Future.wait([
        _gerarRelatorioDespesas(usuarioId, mes: mes),
        _gerarRelatorioPlantoes(usuarioId, mes: mes),
      ]);
      final relatorioDespesas = results[0] as RelatorioDespesasEntity;
      final relatorioPlantoes = results[1] as RelatorioPlantoesEntity;

      meses.add(
        MesComparativo(
          mes: mes,
          totalDespesas: relatorioDespesas.total,
          totalPlantoes: relatorioPlantoes.total,
          totalRecebido: relatorioPlantoes.totalRecebido,
          quantidadeDespesas: relatorioDespesas.quantidade,
          quantidadePlantoes: relatorioPlantoes.quantidade,
        ),
      );
    }

    final variacaoDespesas = _calcularVariacaoPercentual(
      meses.first.totalDespesas,
      meses.last.totalDespesas,
    );
    final variacaoPlantoes = _calcularVariacaoPercentual(
      meses.first.totalPlantoes,
      meses.last.totalPlantoes,
    );

    return ComparativoMensalEntity(
      meses: meses,
      variacaoPercentualDespesas: variacaoDespesas,
      variacaoPercentualPlantoes: variacaoPlantoes,
    );
  }

  double _calcularVariacaoPercentual(double valorAtual, double valorAnterior) {
    if (valorAnterior == 0) return valorAtual > 0 ? 100 : 0;
    return ((valorAtual - valorAnterior) / valorAnterior) * 100;
  }
}
