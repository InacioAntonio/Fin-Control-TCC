import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';

/// Contrato das colunas do relatório Despesas (spec, seção 8).
const colunasDespesas = ['Data', 'Categoria', 'Descrição', 'Valor'];

/// Uma linha por despesa cujo mês da data está no período (RN-01), filtrada
/// pelas categorias escolhidas, em ordem de data.
///
/// O filtro compara pelo **nome** da categoria: o mesmo nome pode existir como
/// categoria do sistema e como cópia do usuário, e o médico enxerga uma só.
TabelaExportacao montarTabelaDespesas(
  Iterable<Despesa> despesas,
  FiltroExportacao filtro,
) {
  final nomes = filtro.categorias.values.toSet();
  final selecionadas =
      despesas
          .where(
            (d) =>
                filtro.contemMes(d.data) &&
                (nomes.isEmpty || nomes.contains(d.categoria.nome)),
          )
          .toList()
        ..sort((a, b) => a.data.compareTo(b.data));

  return TabelaExportacao(
    nome: TipoRelatorio.despesas.label,
    colunas: colunasDespesas,
    linhas: [
      for (final d in selecionadas)
        [
          CelulaData(d.data.isUtc ? d.data.toLocal() : d.data),
          CelulaExportacao.texto(d.categoria.nome),
          CelulaExportacao.texto(d.descricao),
          CelulaMoeda(d.valor),
        ],
    ],
    total: [
      const CelulaTexto('Total'),
      const CelulaVazia(),
      const CelulaVazia(),
      CelulaMoeda(selecionadas.fold(0.0, (s, d) => s + d.valor)),
    ],
  );
}
