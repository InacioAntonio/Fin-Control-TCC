import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';

/// Monta o dashboard financeiro. Receitas e despesas vêm da mesma fonte e da
/// mesma regra da Home e dos Relatórios (`ResultadoMensal`, ADR-0005); só as
/// metas vêm do repositório do dashboard.
class BuscarDashboardUseCase {
  final IFinanceiroDashboardRepository _repository;
  final ObterPlantoesMensaisUseCase _obterPlantoes;
  final ObterDespesasMensaisUseCase _obterDespesas;
  final ObterRecebimentosDoMesUseCase _obterRecebimentos;

  const BuscarDashboardUseCase(
    this._repository,
    this._obterPlantoes,
    this._obterDespesas,
    this._obterRecebimentos,
  );

  Future<DashboardData> call(String usuarioId, int mes, int ano) async {
    final mesReferencia = DateTime(ano, mes);

    final plantoesFuture = _obterPlantoes(
      usuarioId,
      mesReferencia: mesReferencia,
    );
    final despesasFuture = _obterDespesas(
      usuarioId,
      mesReferencia: mesReferencia,
    );
    final recebimentosFuture = _obterRecebimentos(
      usuarioId,
      mesReferencia: mesReferencia,
    );
    final metasFuture = _repository.buscarMetas(usuarioId, mes, ano);

    final resultado = ResultadoMensal.calcular(
      plantoesDoMes: await plantoesFuture,
      despesasDoMes: await despesasFuture,
      recebimentosDoMes: await recebimentosFuture,
    );

    return DashboardData(
      totalReceitas: resultado.totalRecebido,
      totalDespesas: resultado.totalDespesas,
      despesasPorCategoria: resultado.despesasPorCategoria,
      receitasPorHospital: resultado.recebidoPorTipo,
      metas: await metasFuture,
    );
  }
}
