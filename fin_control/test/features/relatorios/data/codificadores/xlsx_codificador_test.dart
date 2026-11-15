import 'package:excel/excel.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/relatorios/data/codificadores/xlsx_codificador.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:flutter_test/flutter_test.dart';

const _codificador = XlsxCodificador();

const _uti = TipoServico(
  id: 'uti',
  usuarioId: 'u1',
  nome: 'UTI Walfredo 12h',
  valorServico: 1500,
);

Servico _plantao(
  DateTime data, {
  double horas = 12,
  double valorHora = 125,
  double recebido = 0,
  StatusServico status = StatusServico.pendente,
  String? observacoes,
}) => Servico(
  id: data.toIso8601String(),
  usuarioId: 'u1',
  tipo: _uti,
  data: data,
  valorHora: valorHora,
  quantidade: horas,
  valorRecebidoReal: recebido,
  status: status,
  tipoPlantao: TipoPlantao.diurno,
  origemPlantao: OrigemPlantao.fixo,
  observacoes: observacoes,
);

/// Relatório Plantões real (montador) → .xlsx → relido do zero.
Sheet _gerarPlantoes(List<Servico> plantoes, {List<String> rodape = const []}) {
  final tabela = montarTabelaPlantoes(
    plantoes,
    FiltroExportacao(
      relatorio: TipoRelatorio.plantoes,
      mesInicial: DateTime(2026, 10),
      mesFinal: DateTime(2026, 10),
      formato: FormatoArquivo.xlsx,
    ),
  );
  final bytes = _codificador.codificar(
    PlanilhaExportacao(
      nomeArquivo: 'x.xlsx',
      tabelas: [tabela],
      rodape: rodape,
    ),
  );
  final relido = Excel.decodeBytes(bytes);
  expect(relido.tables.keys, ['Plantões'], reason: 'sem "Sheet1" sobrando');
  return relido.tables['Plantões']!;
}

CellValue? _v(Sheet aba, int linha, int coluna) => aba
    .cell(CellIndex.indexByColumnRow(columnIndex: coluna, rowIndex: linha))
    .value;

String _texto(CellValue? v) => (v as TextCellValue).value.text ?? '';

double _numero(CellValue? v) => switch (v) {
  DoubleCellValue(:final value) => value,
  IntCellValue(:final value) => value.toDouble(),
  _ => throw TestFailure('esperava número, veio $v (${v.runtimeType})'),
};

final _col = {for (final (i, c) in colunasPlantoes.indexed) c: i};

void main() {
  group('Estrutura', () {
    test('cabeçalho exato na linha 1', () {
      final aba = _gerarPlantoes([_plantao(DateTime(2026, 10, 5))]);
      expect([
        for (var c = 0; c < colunasPlantoes.length; c++) _texto(_v(aba, 0, c)),
      ], colunasPlantoes);
    });

    test('dados, Total, linha em branco e rodapé, nessa ordem', () {
      final aba = _gerarPlantoes(
        [_plantao(DateTime(2026, 10, 5)), _plantao(DateTime(2026, 10, 6))],
        rodape: [
          'Fin-Control · Plantões · out/2026',
          'Gerado em 14/11/2026 09:05',
        ],
      );
      expect(_v(aba, 1, 0), isA<DateCellValue>());
      expect(_v(aba, 2, 0), isA<DateCellValue>());
      expect(_texto(_v(aba, 3, 0)), 'Total');
      expect(_v(aba, 4, 0), isNull);
      expect(_texto(_v(aba, 5, 0)), 'Fin-Control · Plantões · out/2026');
      expect(_texto(_v(aba, 6, 0)), 'Gerado em 14/11/2026 09:05');
    });

    test('mês vazio: cabeçalho e Total zerado', () {
      final aba = _gerarPlantoes(const []);
      expect(_texto(_v(aba, 0, 0)), 'Data');
      expect(_texto(_v(aba, 1, 0)), 'Total');
      expect(_numero(_v(aba, 1, _col['Valor esperado']!)), 0);
    });
  });

  group('Tipos nativos (dá para calcular no Excel)', () {
    const linhaA = 1;
    late Sheet aba;

    setUpAll(() {
      aba = _gerarPlantoes([
        _plantao(
          DateTime(2026, 10, 5),
          recebido: 1500,
          status: StatusServico.pago,
        ),
      ]);
    });

    test('data e competência são datas', () {
      final data = _v(aba, linhaA, _col['Data']!) as DateCellValue;
      expect((data.year, data.month, data.day), (2026, 10, 5));
      final comp = _v(aba, linhaA, _col['Competência']!) as DateCellValue;
      expect((comp.year, comp.month, comp.day), (2026, 10, 1));
    });

    test('valores em R\$ são números com formato de moeda', () {
      for (final nome in [
        'Valor esperado',
        'Recebido',
        'Glosa reconhecida',
        'Glosa contestada',
        'Em aberto',
      ]) {
        final celula = aba.cell(
          CellIndex.indexByColumnRow(
            columnIndex: _col[nome]!,
            rowIndex: linhaA,
          ),
        );
        // No .xlsx todo número é número; o leitor devolve 1500.0 como Int.
        expect(
          celula.value,
          anyOf(isA<DoubleCellValue>(), isA<IntCellValue>()),
          reason: nome,
        );
        expect(
          celula.cellStyle?.numberFormat.formatCode,
          '#,##0.00',
          reason: nome,
        );
      }
      expect(_numero(_v(aba, linhaA, _col['Valor esperado']!)), 1500);
    });

    test('horas inteiras são número inteiro', () {
      expect(_v(aba, linhaA, _col['Horas']!), const IntCellValue(12));
    });

    test('só as colunas de texto são texto', () {
      for (final nome in [
        'Serviço (local)',
        'Tipo de plantão',
        'Origem',
        'Status',
      ]) {
        expect(
          _v(aba, linhaA, _col[nome]!),
          isA<TextCellValue>(),
          reason: nome,
        );
      }
      expect(_texto(_v(aba, linhaA, _col['Status']!)), 'PAGO');
      expect(_texto(_v(aba, linhaA, _col['Origem']!)), 'Fixo');
    });

    test('opcional vazio é célula vazia, não texto vazio', () {
      expect(_v(aba, linhaA, _col['Observações']!), isNull);
      expect(_v(aba, linhaA, _col['Nota fiscal']!), isNull);
    });
  });

  group('Soma da coluna no arquivo == Total do domínio', () {
    test('Valor esperado, Recebido e Em aberto', () {
      final plantoes = [
        _plantao(
          DateTime(2026, 10, 5),
          recebido: 1500,
          status: StatusServico.pago,
        ),
        _plantao(
          DateTime(2026, 10, 12),
          horas: 24,
          valorHora: 100,
          recebido: 2000,
          status: StatusServico.pagoParcial,
        ),
        _plantao(DateTime(2026, 10, 19)),
        _plantao(DateTime(2026, 10, 20), horas: 1, valorHora: 0.1),
        _plantao(DateTime(2026, 10, 21), horas: 1, valorHora: 0.2),
      ];
      final aba = _gerarPlantoes(plantoes);
      final linhaTotal = plantoes.length + 1;

      for (final nome in ['Valor esperado', 'Recebido', 'Em aberto', 'Horas']) {
        final c = _col[nome]!;
        var soma = 0.0;
        for (var l = 1; l < linhaTotal; l++) {
          soma += _numero(_v(aba, l, c));
        }
        expect(
          (soma * 100).round() / 100,
          _numero(_v(aba, linhaTotal, c)),
          reason: nome,
        );
      }
      expect(_numero(_v(aba, linhaTotal, _col['Valor esperado']!)), 5400.3);
    });
  });

  group('Texto sujo', () {
    test('fórmula fica como texto, sem apóstrofo', () {
      final aba = _gerarPlantoes([
        _plantao(DateTime(2026, 10, 5), observacoes: '=SOMA(A1:A9)'),
      ]);
      final obs = _v(aba, 1, _col['Observações']!);
      expect(obs, isA<TextCellValue>());
      expect(_texto(obs), '=SOMA(A1:A9)');
    });

    test('; aspas, quebra de linha, acento e emoji preservados', () {
      const obs = 'Clínica "São Lucas"; ala B\nplantão 🩺';
      final aba = _gerarPlantoes([
        _plantao(DateTime(2026, 10, 5), observacoes: obs),
      ]);
      expect(_texto(_v(aba, 1, _col['Observações']!)), obs);
    });
  });

  group('Várias abas', () {
    test('uma aba por tabela, na ordem, sem "Sheet1"', () {
      TabelaExportacao t(String nome) =>
          TabelaExportacao(nome: nome, colunas: const ['A'], linhas: const []);
      final bytes = _codificador.codificar(
        PlanilhaExportacao(
          nomeArquivo: 'x.xlsx',
          tabelas: [t('Balanço'), t('Plantões'), t('Despesas')],
          rodape: const [],
        ),
      );
      final relido = Excel.decodeBytes(bytes);
      expect(relido.tables.keys, ['Balanço', 'Plantões', 'Despesas']);
      expect(relido.getDefaultSheet(), 'Balanço');
    });
  });

  group('Pior caso', () {
    test('sem tabela → ArgumentError', () {
      expect(
        () => _codificador.codificar(
          const PlanilhaExportacao(nomeArquivo: 'x', tabelas: [], rodape: []),
        ),
        throwsArgumentError,
      );
    });

    test('abas com nome repetido → ArgumentError', () {
      final t = TabelaExportacao(
        nome: 'T',
        colunas: const ['A'],
        linhas: const [],
      );
      expect(
        () => _codificador.codificar(
          PlanilhaExportacao(
            nomeArquivo: 'x',
            tabelas: [t, t],
            rodape: const [],
          ),
        ),
        throwsArgumentError,
      );
    });
  });
}
