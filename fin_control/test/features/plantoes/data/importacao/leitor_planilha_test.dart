import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fin_control/features/plantoes/data/importacao/leitor_planilha_impl.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/services/interpretar_linhas_importacao.dart';
import 'package:fin_control/features/relatorios/data/codificadores/csv_codificador.dart';
import 'package:fin_control/features/relatorios/data/codificadores/xlsx_codificador.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:flutter_test/flutter_test.dart';

const _leitor = LeitorPlanilha();

/// Relatório Plantões como a exportação gera: 2 plantões + Total + rodapé.
PlanilhaExportacao _relatorioExportado() {
  List<CelulaExportacao> linha(
    DateTime data,
    String servico,
    double esperado,
    double recebido,
    String obs,
  ) => [
    CelulaData(data),
    CelulaCompetencia(data),
    CelulaTexto(servico),
    const CelulaTexto('Noturno'),
    const CelulaVazia(),
    CelulaNumero(12),
    CelulaMoeda(esperado),
    CelulaMoeda(recebido),
    CelulaMoeda(0),
    CelulaMoeda(0),
    CelulaMoeda(esperado - recebido),
    const CelulaTexto('PAGO'),
    const CelulaVazia(),
    CelulaExportacao.texto(obs),
  ];

  return PlanilhaExportacao(
    nomeArquivo: 'fincontrol_plantoes_2026-10.xlsx',
    tabelas: [
      TabelaExportacao(
        nome: 'Plantões',
        colunas: colunasPlantoes,
        linhas: [
          linha(DateTime(2026, 10, 5), 'UTI Walfredo', 1500, 1500, ''),
          linha(
            DateTime(2026, 10, 12),
            'PS Clóvis; ala B',
            2400,
            2000,
            '=troca "com" Ana',
          ),
        ],
        total: [
          const CelulaTexto('Total'),
          for (var i = 1; i < colunasPlantoes.length; i++) const CelulaVazia(),
        ],
      ),
    ],
    rodape: const ['Fin-Control · Plantões · out/2026', 'Gerado em 14/11/2026'],
  );
}

PreviaImportacao _interpretar(List<List<Object?>> linhas) =>
    interpretarLinhasImportacao(
      nomeArquivo: 'x',
      linhas: linhas,
      servicos: const [],
      plantoes: const <Servico>[],
    );

List<int> _xlsx(void Function(Sheet aba) preencher) {
  final excel = Excel.createExcel();
  preencher(excel[excel.getDefaultSheet()!]);
  return excel.encode()!;
}

void _escrever(Sheet aba, int linha, List<CellValue?> valores) {
  for (final (coluna, v) in valores.indexed) {
    if (v == null) continue;
    aba.updateCell(
      CellIndex.indexByColumnRow(columnIndex: coluna, rowIndex: linha),
      v,
    );
  }
}

void main() {
  group('melhor caso: ida e volta com a exportação', () {
    test('.xlsx exportado volta com datas, números e textos', () {
      final bytes = const XlsxCodificador().codificar(_relatorioExportado());
      final linhas = _leitor.ler(
        ArquivoPlanilha(nome: 'plantoes.xlsx', bytes: bytes),
      );
      final previa = _interpretar(linhas);

      expect(previa.linhas, hasLength(2)); // sem Total e rodapé
      final [a, b] = previa.linhas;
      expect(a.situacao, SituacaoLinha.nova);
      expect(a.data, DateTime(2026, 10, 5));
      expect(a.competencia, DateTime(2026, 10));
      expect(a.valorEsperado, 1500);
      expect(a.recebido, 1500);
      expect(a.horas, 12);
      expect(a.tipoPlantao, TipoPlantao.noturno);
      expect(b.servico, 'PS Clóvis; ala B');
      expect(b.observacoes, '=troca "com" Ana');
      expect(previa.colunas.every((c) => !c.foiRenomeada), isTrue);
    });

    test('.csv exportado volta igual (BOM, ";", aspas e escape \')', () {
      final planilha = _relatorioExportado();
      final bytes = const CsvCodificador().codificar(
        PlanilhaExportacao(
          nomeArquivo: 'p.csv',
          tabelas: planilha.tabelas,
          rodape: const [],
        ),
      );
      final previa = _interpretar(
        _leitor.ler(ArquivoPlanilha(nome: 'P.CSV', bytes: bytes)),
      );

      expect(previa.linhas, hasLength(2));
      final [a, b] = previa.linhas;
      expect(a.data, DateTime(2026, 10, 5));
      expect(a.valorEsperado, 1500);
      expect(b.servico, 'PS Clóvis; ala B');
      expect(b.recebido, 2000);
      expect(b.observacoes, '=troca "com" Ana');
    });
  });

  group('planilhas próprias', () {
    test('.xlsx com título, sinônimos e colunas em outra ordem', () {
      final bytes = _xlsx((aba) {
        _escrever(aba, 0, [TextCellValue('Meus plantões')]);
        _escrever(aba, 2, [
          TextCellValue('Hospital'),
          TextCellValue('Honorário'),
          TextCellValue('Data'),
        ]);
        _escrever(aba, 3, [
          TextCellValue('UTI Walfredo'),
          const DoubleCellValue(1450.5),
          const DateCellValue(year: 2026, month: 10, day: 5),
        ]);
        _escrever(aba, 4, [
          TextCellValue('PS Clóvis'),
          const IntCellValue(1200),
          TextCellValue('06/10/2026'),
        ]);
      });
      final previa = _interpretar(
        _leitor.ler(ArquivoPlanilha(nome: 'meus.xlsx', bytes: bytes)),
      );

      expect(previa.linhas.map((l) => l.numero), [4, 5]);
      expect(previa.linhas.first.valorEsperado, 1450.5);
      expect(previa.linhas.first.data, DateTime(2026, 10, 5));
      expect(previa.linhas.last.data, DateTime(2026, 10, 6));
      expect(
        previa.colunas.where((c) => c.foiRenomeada).map((c) => c.titulo),
        containsAll(['Hospital', 'Honorário']),
      );
    });

    test(
      '.xlsx com fórmula no valor: erro com instrução, não número errado',
      () {
        final bytes = _xlsx((aba) {
          _escrever(aba, 0, [
            TextCellValue('Data'),
            TextCellValue('Local'),
            TextCellValue('Valor'),
          ]);
          _escrever(aba, 1, [
            TextCellValue('05/10/2026'),
            TextCellValue('UTI'),
            const FormulaCellValue('B2*12'),
          ]);
        });
        final previa = _interpretar(
          _leitor.ler(ArquivoPlanilha(nome: 'f.xlsx', bytes: bytes)),
        );
        expect(previa.linhas.single.situacao, SituacaoLinha.erro);
        expect(previa.linhas.single.erros.single, contains('fórmula'));
      },
    );

    test('CSV com vírgula e decimal com ponto', () {
      final linhas = lerCsv(
        'Data,Local,Valor\n05/10/2026,"UTI, ala 2",1450.00\n',
      );
      expect(linhas, [
        ['Data', 'Local', 'Valor'],
        ['05/10/2026', 'UTI, ala 2', '1450.00'],
      ]);
      expect(_interpretar(linhas).linhas.single.valorEsperado, 1450);
    });

    test('CSV com tab', () {
      expect(lerCsv('Data\tLocal\tValor\r\n05/10/2026\tUTI\t1450'), [
        ['Data', 'Local', 'Valor'],
        ['05/10/2026', 'UTI', '1450'],
      ]);
    });

    test('CSV em Latin-1 (Excel no Windows)', () {
      final bytes = latin1.encode(
        'Data;Serviço;Valor\r\n05/10/2026;Clínica São Lucas;1.450,00\r\n',
      );
      final previa = _interpretar(
        _leitor.ler(ArquivoPlanilha(nome: 'win.csv', bytes: bytes)),
      );
      expect(previa.linhas.single.servico, 'Clínica São Lucas');
      expect(previa.linhas.single.valorEsperado, 1450);
    });
  });

  group('bordas do CSV', () {
    test('quebra de linha dentro de aspas fica na mesma célula', () {
      expect(lerCsv('a;b\n"linha 1\nlinha 2";x\n'), [
        ['a', 'b'],
        ['linha 1\nlinha 2', 'x'],
      ]);
    });

    test('linhas vazias são mantidas (número da linha bate)', () {
      expect(lerCsv('a\n\nb'), [
        ['a'],
        [null],
        ['b'],
      ]);
    });

    test("só tira o ' de escape antes de = + - @", () {
      expect(lerCsv("'=1;'-2;'normal"), [
        ['=1', '-2', "'normal"],
      ]);
    });
  });

  group('pior caso: arquivo inválido', () {
    void falha(ArquivoPlanilha a, String trecho) => expect(
      () => _leitor.ler(a),
      throwsA(
        isA<PlanilhaInvalida>().having(
          (e) => e.mensagem,
          'm',
          contains(trecho),
        ),
      ),
    );

    test('vazio', () {
      falha(const ArquivoPlanilha(nome: 'a.xlsx', bytes: []), 'vazio');
    });

    test('formato não aceito (.xls, .pdf)', () {
      falha(const ArquivoPlanilha(nome: 'a.xls', bytes: [1]), 'Formato');
      falha(const ArquivoPlanilha(nome: 'a.pdf', bytes: [1]), 'Formato');
    });

    test('.xlsx corrompido', () {
      falha(
        ArquivoPlanilha(nome: 'a.xlsx', bytes: utf8.encode('não é zip')),
        'Não foi possível ler',
      );
    });

    test('maior que 5 MB', () {
      falha(
        ArquivoPlanilha(
          nome: 'a.csv',
          bytes: List.filled(5 * 1024 * 1024 + 1, 65),
        ),
        '5 MB',
      );
    });
  });
}
