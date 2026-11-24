import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_despesas_entity.dart';

class GerarRelatorioDespesasUseCase {
  final ObterDespesasMensaisUseCase _obterDespesas;

  GerarRelatorioDespesasUseCase(this._obterDespesas);

  Future<RelatorioDespesasEntity> call(
    String usuarioId, {
    DateTime? mes,
  }) async {
    final mesReferencia = mes ?? DateTime.now();
    final despesas = await _obterDespesas(
      usuarioId,
      mesReferencia: mesReferencia,
    );

    final porCategoria = <String, double>{};
    final itens = <ItemDespesaRelatorio>[];

    for (final despesa in despesas) {
      final categoriaNome = despesa.categoria.nome;
      porCategoria[categoriaNome] =
          (porCategoria[categoriaNome] ?? 0) + despesa.valor;

      itens.add(
        ItemDespesaRelatorio(
          id: despesa.id,
          descricao: despesa.descricao,
          categoria: categoriaNome,
          valor: despesa.valor,
          data: despesa.data,
        ),
      );
    }

    final total = despesas.fold<double>(0, (sum, d) => sum + d.valor);

    return RelatorioDespesasEntity(
      mes: mesReferencia,
      total: total,
      quantidade: despesas.length,
      porCategoria: porCategoria,
      itens: itens,
    );
  }
}
