import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_plantoes_entity.dart';

class GerarRelatorioPlantoesUseCase {
  final ObterPlantoesMensaisUseCase _obterPlantoes;
  final ObterRecebimentosDoMesUseCase _obterRecebimentos;

  GerarRelatorioPlantoesUseCase(this._obterPlantoes, this._obterRecebimentos);

  Future<RelatorioPlantoesEntity> call(
    String usuarioId, {
    DateTime? mes,
  }) async {
    final mesReferencia = mes ?? DateTime.now();
    final plantoesDoMes = await _obterPlantoes(
      usuarioId,
      mesReferencia: mesReferencia,
    );
    // Plantão cancelado não é trabalho nem receita do mês.
    final plantoes = plantoesDoMes
        .where((p) => p.status != StatusServico.cancelado)
        .toList();
    final resultado = ResultadoMensal.calcular(
      plantoesDoMes: plantoesDoMes,
      despesasDoMes: const [],
      recebimentosDoMes: await _obterRecebimentos(
        usuarioId,
        mesReferencia: mesReferencia,
      ),
    );

    final porTipoServico = <String, double>{};
    final itens = <ItemPlantaoRelatorio>[];
    double horasTrabalhadas = 0;

    for (final plantao in plantoes) {
      final tipoNome = plantao.tipo.nome;
      porTipoServico[tipoNome] =
          (porTipoServico[tipoNome] ?? 0) + plantao.valorEsperado;

      horasTrabalhadas += plantao.quantidade;

      itens.add(
        ItemPlantaoRelatorio(
          id: plantao.id,
          tipoServico: tipoNome,
          data: plantao.data,
          valor: plantao.valorEsperado,
          quantidade: plantao.quantidade,
        ),
      );
    }

    return RelatorioPlantoesEntity(
      mes: mesReferencia,
      // Previsto, recebido e contagem vêm da mesma fonte da Home (ADR-0005).
      total: resultado.totalPrevisto,
      totalRecebido: resultado.totalRecebido,
      quantidade: resultado.quantidadePlantoes,
      horasTrabalhadas: horasTrabalhadas,
      porTipoServico: porTipoServico,
      itens: itens,
    );
  }
}
