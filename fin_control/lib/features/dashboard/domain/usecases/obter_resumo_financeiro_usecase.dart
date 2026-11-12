import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';
import 'package:fin_control/features/despesas/domain/entities/totais_despesas.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:fin_control/features/plantoes/domain/entities/totais_plantoes.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class ObterResumoFinanceiroUseCase {
  final ObterDespesasMensaisUseCase _obterDespesasMensais;
  final ObterPlantoesMensaisUseCase _obterPlantoesMensais;
  final ObterRecebimentosDoMesUseCase _obterRecebimentosDoMes;
  final IServicoRepository? _servicoRepository;

  const ObterResumoFinanceiroUseCase({
    required ObterDespesasMensaisUseCase obterDespesasMensaisUseCase,
    required ObterPlantoesMensaisUseCase obterPlantoesMensaisUseCase,
    required ObterRecebimentosDoMesUseCase obterRecebimentosDoMesUseCase,
    IServicoRepository? servicoRepository,
  }) : _obterDespesasMensais = obterDespesasMensaisUseCase,
       _obterPlantoesMensais = obterPlantoesMensaisUseCase,
       _obterRecebimentosDoMes = obterRecebimentosDoMesUseCase,
       _servicoRepository = servicoRepository;

  Future<ResumoFinanceiroEntity> call(
    String usuarioId, {
    DateTime? mesReferencia,
  }) async {
    final despesas = await _obterDespesasMensais(
      usuarioId,
      mesReferencia: mesReferencia,
    );
    final plantoesMes = await _obterPlantoesMensais(
      usuarioId,
      mesReferencia: mesReferencia,
    );

    // Consome o mesmo IServicoRepository que a aba Plantões usa.
    // Isso garante que plantões pendentes de qualquer mês sejam contabilizados.
    final repo = _servicoRepository;
    final todosPlantoes = repo != null
        ? await repo.buscarPorUsuario(usuarioId)
        : plantoesMes;

    // Regra única de saldo (ADR-0005): recebido − despesas, por competência.
    final resultado = ResultadoMensal.calcular(
      plantoesDoMes: plantoesMes,
      despesasDoMes: despesas,
      recebimentosDoMes: await _obterRecebimentosDoMes(
        usuarioId,
        mesReferencia: mesReferencia,
      ),
    );
    final totalDespesas = resultado.totalDespesas;

    // Saldo pendente: todos os plantões a receber, de qualquer mês. Mesma
    // função que o totalizador do Histórico usa (docs/RULES.md, R6).
    final pendentes = TotaisPlantoes.calcular(todosPlantoes);

    final totaisDespesas = TotaisDespesas.calcular(despesas);

    return ResumoFinanceiroEntity(
      saldoMes: resultado.saldo,
      saldoPendente: pendentes.aReceber,
      totalDespesasMes: totalDespesas,
      // Card "Plantões" do mês: mesmo previsto e mesma contagem dos Relatórios.
      totalPlantoesMes: resultado.totalPrevisto,
      totalRecebidoMes: resultado.totalRecebido,
      quantidadeDespesas: despesas.length,
      quantidadePlantoes: resultado.quantidadePlantoes,
      quantidadePendentes: pendentes.quantidadeAReceber,
      categoriaMaiorDespesa: totaisDespesas.categoriaMaiorGasto,
      valorMaiorDespesa: totaisDespesas.valorMaiorGasto,
    );
  }
}
