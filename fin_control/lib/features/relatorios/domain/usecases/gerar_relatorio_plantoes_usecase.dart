import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_plantoes_entity.dart';

class GerarRelatorioPlantoesUseCase {
  final ObterPlantoesMensaisUseCase _obterPlantoes;

  GerarRelatorioPlantoesUseCase(this._obterPlantoes);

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
    final totalRecebido = ResultadoMensal.calcular(
      plantoesDoMes: plantoes,
      despesasDoMes: const [],
    ).totalRecebido;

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

    final total = plantoes.fold<double>(0, (sum, p) => sum + p.valorEsperado);

    return RelatorioPlantoesEntity(
      mes: mesReferencia,
      total: total,
      totalRecebido: totalRecebido,
      quantidade: plantoes.length,
      horasTrabalhadas: horasTrabalhadas,
      porTipoServico: porTipoServico,
      itens: itens,
    );
  }
}
