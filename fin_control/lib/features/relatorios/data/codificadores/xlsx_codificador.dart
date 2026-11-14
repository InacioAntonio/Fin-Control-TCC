import 'package:excel/excel.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/codificador_planilha.dart';

/// .xlsx com tipos nativos (spec, RN-08): valores em R$ e horas são números,
/// datas e competências são datas, só texto livre é texto. Uma aba por
/// tabela; cabeçalho na linha 1; Total, uma linha em branco e o rodapé.
class XlsxCodificador implements ICodificadorPlanilha {
  const XlsxCodificador();

  // Códigos no padrão interno do .xlsx; o Excel exibe conforme o idioma
  // (em pt-BR: 1.450,00 e 05/10/2026).
  static const _formatoMoeda = CustomNumericNumFormat(formatCode: '#,##0.00');
  static const _formatoData = CustomDateTimeNumFormat(formatCode: 'dd/mm/yyyy');
  static const _formatoCompetencia = CustomDateTimeNumFormat(
    formatCode: 'mm/yyyy',
  );

  @override
  List<int> codificar(PlanilhaExportacao planilha) {
    final nomes = planilha.tabelas.map((t) => t.nome).toList();
    if (nomes.isEmpty) {
      throw ArgumentError('A planilha não tem nenhuma tabela.');
    }
    if (nomes.toSet().length != nomes.length) {
      throw ArgumentError('Abas com nome repetido: $nomes.');
    }

    final excel = Excel.createExcel();
    final abaPadrao = excel.getDefaultSheet();
    for (final tabela in planilha.tabelas) {
      _escrever(excel[tabela.nome], tabela, planilha.rodape);
    }
    if (abaPadrao != null && !nomes.contains(abaPadrao)) {
      excel.delete(abaPadrao);
    }
    excel.setDefaultSheet(nomes.first);

    final bytes = excel.encode();
    if (bytes == null) throw StateError('Falha ao gerar o arquivo .xlsx.');
    return bytes;
  }

  void _escrever(Sheet aba, TabelaExportacao tabela, List<String> rodape) {
    var linha = 0;
    final negrito = CellStyle(bold: true);

    for (final (coluna, titulo) in tabela.colunas.indexed) {
      _gravar(aba, linha, coluna, TextCellValue(titulo), negrito);
    }
    for (final celulas in tabela.linhas) {
      linha++;
      _gravarLinha(aba, linha, celulas, negrito: false);
    }
    if (tabela.total != null) {
      linha++;
      _gravarLinha(aba, linha, tabela.total!, negrito: true);
    }
    linha++; // linha em branco antes do rodapé
    for (final texto in rodape) {
      linha++;
      _gravar(aba, linha, 0, TextCellValue(texto), null);
    }
  }

  void _gravarLinha(
    Sheet aba,
    int linha,
    List<CelulaExportacao> celulas, {
    required bool negrito,
  }) {
    for (final (coluna, celula) in celulas.indexed) {
      final (valor, formato) = _converter(celula);
      if (valor == null) continue;
      _gravar(
        aba,
        linha,
        coluna,
        valor,
        (negrito || formato != null)
            ? CellStyle(
                bold: negrito,
                numberFormat: formato ?? NumFormat.standard_0,
              )
            : null,
      );
    }
  }

  (CellValue?, NumFormat?) _converter(CelulaExportacao c) => switch (c) {
    CelulaTexto(:final valor) => (TextCellValue(valor), null),
    CelulaMoeda(:final valor) => (DoubleCellValue(valor), _formatoMoeda),
    CelulaNumero(:final valor) => (
      valor == valor.roundToDouble()
          ? IntCellValue(valor.toInt())
          : DoubleCellValue(valor.toDouble()),
      null,
    ),
    CelulaData(:final valor) => (
      DateCellValue(year: valor.year, month: valor.month, day: valor.day),
      _formatoData,
    ),
    CelulaCompetencia(:final valor) => (
      DateCellValue(year: valor.year, month: valor.month, day: 1),
      _formatoCompetencia,
    ),
    CelulaVazia() => (null, null),
  };

  void _gravar(
    Sheet aba,
    int linha,
    int coluna,
    CellValue valor,
    CellStyle? estilo,
  ) => aba.updateCell(
    CellIndex.indexByColumnRow(columnIndex: coluna, rowIndex: linha),
    valor,
    cellStyle: estilo,
  );
}
