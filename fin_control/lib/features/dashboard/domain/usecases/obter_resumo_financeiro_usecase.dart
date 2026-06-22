import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class ObterResumoFinanceiroUseCase {
  final ObterDespesasMensaisUseCase _obterDespesasMensais;
  final ObterPlantoesMensaisUseCase _obterPlantoesMensais;

  const ObterResumoFinanceiroUseCase({
    required ObterDespesasMensaisUseCase obterDespesasMensaisUseCase,
    required ObterPlantoesMensaisUseCase obterPlantoesMensaisUseCase,
  }) : _obterDespesasMensais = obterDespesasMensaisUseCase,
       _obterPlantoesMensais = obterPlantoesMensaisUseCase;

  Future<ResumoFinanceiroEntity> call(
    String usuarioId, {
    DateTime? mesReferencia,
  }) async {
    final despesas = await _obterDespesasMensais(
      usuarioId,
      mesReferencia: mesReferencia,
    );
    final plantoes = await _obterPlantoesMensais(
      usuarioId,
      mesReferencia: mesReferencia,
    );

    final totalDespesas = despesas.fold<double>(0, (sum, d) => sum + d.valor);

    double totalPlantoesRecebido = 0;
    double totalPlantoesPendente = 0;
    for (final p in plantoes) {
      final valor = p.valorEsperado;
      if (p.status == StatusServico.pendente || p.status == StatusServico.atrasado) {
        totalPlantoesPendente += valor;
      } else if (p.status == StatusServico.pago || p.status == StatusServico.pagoParcial) {
        totalPlantoesRecebido += p.valorRecebidoReal;
      }
    }
    final totalPlantoes = totalPlantoesRecebido + totalPlantoesPendente;

    String? categoriaMaior;
    double? valorMaior;

    if (despesas.isNotEmpty) {
      final mapaCategorias = <String, double>{};
      for (final despesa in despesas) {
        final nome = despesa.categoria.nome;
        mapaCategorias[nome] = (mapaCategorias[nome] ?? 0) + despesa.valor;
      }

      var maxValor = 0.0;
      for (final entry in mapaCategorias.entries) {
        if (entry.value > maxValor) {
          maxValor = entry.value;
          categoriaMaior = entry.key;
          valorMaior = entry.value;
        }
      }
    }

    return ResumoFinanceiroEntity(
      saldoMes: totalPlantoesRecebido - totalDespesas,
      saldoPendente: totalPlantoesPendente,
      totalDespesasMes: totalDespesas,
      totalPlantoesMes: totalPlantoes,
      quantidadeDespesas: despesas.length,
      quantidadePlantoes: plantoes.length,
      categoriaMaiorDespesa: categoriaMaior,
      valorMaiorDespesa: valorMaior,
    );
  }
}
