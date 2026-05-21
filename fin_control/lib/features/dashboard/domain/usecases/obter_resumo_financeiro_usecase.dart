import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';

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
    final totalPlantoes = plantoes.fold<double>(
      0,
      (sum, p) => sum + p.valorEsperado,
    );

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
      totalPendente: totalPlantoes - totalDespesas,
      totalDespesasMes: totalDespesas,
      totalPlantoesMes: totalPlantoes,
      quantidadeDespesas: despesas.length,
      quantidadePlantoes: plantoes.length,
      categoriaMaiorDespesa: categoriaMaior,
      valorMaiorDespesa: valorMaior,
    );
  }
}
