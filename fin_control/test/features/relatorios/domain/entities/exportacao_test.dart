import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:flutter_test/flutter_test.dart';

FiltroExportacao _filtro({
  TipoRelatorio relatorio = TipoRelatorio.plantoes,
  DateTime? de,
  DateTime? ate,
  FormatoArquivo formato = FormatoArquivo.xlsx,
  FiltroStatusPlantao status = FiltroStatusPlantao.todos,
  Map<String, String> servicos = const {},
  Map<String, String> categorias = const {},
  bool soComGlosa = false,
}) => FiltroExportacao(
  relatorio: relatorio,
  mesInicial: de ?? DateTime(2026, 10),
  mesFinal: ate ?? de ?? DateTime(2026, 10),
  formato: formato,
  status: status,
  servicos: servicos,
  categorias: categorias,
  soComGlosa: soComGlosa,
);

void main() {
  group('Rótulos (contrato com a spec)', () {
    test('nomes dos relatórios', () {
      expect(TipoRelatorio.values.map((t) => t.label).toList(), [
        'Plantões',
        'Pagamentos e glosas',
        'Por serviço',
        'Despesas',
        'Balanço mensal',
        'Completo',
      ]);
    });

    test('filtros de status de plantão', () {
      expect(FiltroStatusPlantao.values.map((s) => s.label).toList(), [
        'Todos',
        'A receber',
        'Recebidos',
        'Divergentes',
      ]);
    });

    test('só o Completo é restrito ao .xlsx', () {
      for (final t in TipoRelatorio.values) {
        expect(t.aceitaCsv, t != TipoRelatorio.completo, reason: t.label);
      }
    });
  });

  group('FiltroExportacao.meses (competências do intervalo)', () {
    test('um mês', () {
      expect(_filtro().meses, [DateTime(2026, 10)]);
    });

    test('intervalo no mesmo ano', () {
      expect(_filtro(de: DateTime(2026, 10), ate: DateTime(2026, 12)).meses, [
        DateTime(2026, 10),
        DateTime(2026, 11),
        DateTime(2026, 12),
      ]);
    });

    test('virada de ano: nov/2026 a fev/2027 = 4 meses', () {
      expect(_filtro(de: DateTime(2026, 11), ate: DateTime(2027, 2)).meses, [
        DateTime(2026, 11),
        DateTime(2026, 12),
        DateTime(2027),
        DateTime(2027, 2),
      ]);
    });

    test('dia e hora são descartados (mês = dia 1)', () {
      final f = _filtro(
        de: DateTime(2026, 10, 31, 23, 59),
        ate: DateTime(2026, 11, 15),
      );
      expect(f.mesInicial, DateTime(2026, 10));
      expect(f.mesFinal, DateTime(2026, 11));
      expect(f.meses, [DateTime(2026, 10), DateTime(2026, 11)]);
    });

    test('período invertido não gera meses', () {
      expect(
        _filtro(de: DateTime(2026, 12), ate: DateTime(2026, 10)).meses,
        isEmpty,
      );
    });
  });

  group('FiltroExportacao.contemMes', () {
    final f = _filtro(de: DateTime(2026, 11), ate: DateTime(2027, 1));

    test('bordas do intervalo, por mês (dia e hora não importam)', () {
      expect(f.contemMes(DateTime(2026, 10, 31, 23, 59)), isFalse);
      expect(f.contemMes(DateTime(2026, 11)), isTrue);
      expect(f.contemMes(DateTime(2026, 12, 15)), isTrue);
      expect(f.contemMes(DateTime(2027, 1, 31, 23, 59)), isTrue);
      expect(f.contemMes(DateTime(2027, 2)), isFalse);
    });

    test('data em UTC é avaliada no horário local', () {
      final utc = DateTime.utc(2026, 11, 1, 12);
      final local = utc.toLocal();
      expect(
        f.contemMes(utc),
        f.contemMes(DateTime(local.year, local.month, local.day)),
      );
    });
  });

  group('FiltroExportacao.validar', () {
    test('filtro válido → null', () {
      expect(_filtro().validar(), isNull);
      expect(
        _filtro(
          formato: FormatoArquivo.csv,
          status: FiltroStatusPlantao.aReceber,
        ).validar(),
        isNull,
      );
    });

    test('"até" antes de "de" → erro', () {
      expect(
        _filtro(de: DateTime(2026, 12), ate: DateTime(2026, 10)).validar(),
        'O mês final não pode ser antes do inicial.',
      );
    });

    test('Completo em CSV → erro', () {
      expect(
        _filtro(
          relatorio: TipoRelatorio.completo,
          formato: FormatoArquivo.csv,
        ).validar(),
        'O relatório Completo só pode ser exportado em Excel (.xlsx).',
      );
    });
  });

  group('nomeArquivo (RF-09)', () {
    test('um mês, xlsx', () {
      expect(nomeArquivo(_filtro()), 'fincontrol_plantoes_2026-10.xlsx');
    });

    test('intervalo, csv', () {
      expect(
        nomeArquivo(
          _filtro(
            relatorio: TipoRelatorio.pagamentos,
            de: DateTime(2026, 1),
            ate: DateTime(2026, 6),
            formato: FormatoArquivo.csv,
          ),
        ),
        'fincontrol_pagamentos_2026-01_a_2026-06.csv',
      );
    });

    test('slugs sem acento nem espaço para todos os relatórios', () {
      expect(
        TipoRelatorio.values.map((t) => nomeArquivo(_filtro(relatorio: t))),
        [
          'fincontrol_plantoes_2026-10.xlsx',
          'fincontrol_pagamentos_2026-10.xlsx',
          'fincontrol_por_servico_2026-10.xlsx',
          'fincontrol_despesas_2026-10.xlsx',
          'fincontrol_balanco_2026-10.xlsx',
          'fincontrol_completo_2026-10.xlsx',
        ],
      );
    });
  });

  group('rodapeExportacao (RF-10)', () {
    final geradoEm = DateTime(2026, 11, 14, 9, 5);

    test('sem filtros', () {
      expect(rodapeExportacao(_filtro(), geradoEm: geradoEm), [
        'Fin-Control · Plantões · out/2026 · Todos os serviços · Status: Todos',
        'Gerado em 14/11/2026 09:05',
      ]);
    });

    test('intervalo com serviços e status', () {
      expect(
        rodapeExportacao(
          _filtro(
            de: DateTime(2026, 11),
            ate: DateTime(2027, 2),
            status: FiltroStatusPlantao.aReceber,
            servicos: {'a': 'UTI Walfredo 12h', 'b': 'PS Clóvis'},
          ),
          geradoEm: geradoEm,
        ).first,
        'Fin-Control · Plantões · nov/2026 a fev/2027 · '
        'Serviços: UTI Walfredo 12h, PS Clóvis · Status: A receber',
      );
    });

    test('cada relatório mostra só os seus filtros', () {
      String linha(FiltroExportacao f) =>
          rodapeExportacao(f, geradoEm: geradoEm).first;

      expect(
        linha(_filtro(relatorio: TipoRelatorio.pagamentos, soComGlosa: true)),
        'Fin-Control · Pagamentos e glosas · out/2026 · Todos os serviços · Só com glosa',
      );
      expect(
        linha(
          _filtro(
            relatorio: TipoRelatorio.despesas,
            categorias: {'c': 'Combustível'},
          ),
        ),
        'Fin-Control · Despesas · out/2026 · Categorias: Combustível',
      );
      expect(
        linha(_filtro(relatorio: TipoRelatorio.balanco)),
        'Fin-Control · Balanço mensal · out/2026',
      );
      expect(
        linha(_filtro(relatorio: TipoRelatorio.porServico)),
        'Fin-Control · Por serviço · out/2026',
      );
    });
  });

  group('CelulaExportacao (tipos preservados)', () {
    test('moeda arredonda em centavos (0,1 + 0,2 = 0,30)', () {
      expect(CelulaMoeda(0.1 + 0.2).valor, 0.3);
      expect(CelulaMoeda(1450.005).valor, 1450.01);
      expect(CelulaMoeda(-180).valor, -180.0);
      // -0,001 arredondado não pode virar "-0,00" na planilha.
      expect(CelulaMoeda(-0.001).valor.isNegative, isFalse);
    });

    test('NaN ou infinito é recusado (não vai para o Excel)', () {
      expect(() => CelulaMoeda(double.nan), throwsArgumentError);
      expect(() => CelulaMoeda(double.infinity), throwsArgumentError);
      expect(() => CelulaNumero(double.nan), throwsArgumentError);
    });

    test('data descarta a hora; competência vira dia 1', () {
      expect(
        CelulaData(DateTime(2026, 10, 5, 22, 30)).valor,
        DateTime(2026, 10, 5),
      );
      expect(
        CelulaCompetencia(DateTime(2026, 10, 19)).valor,
        DateTime(2026, 10),
      );
    });

    test('texto nulo ou vazio vira célula vazia', () {
      expect(CelulaExportacao.texto(null), const CelulaVazia());
      expect(CelulaExportacao.texto('   '), const CelulaVazia());
      expect(
        CelulaExportacao.texto('PS Clóvis'),
        const CelulaTexto('PS Clóvis'),
      );
    });

    test('igualdade por tipo e valor', () {
      expect(CelulaMoeda(10), CelulaMoeda(10));
      expect(CelulaMoeda(10), isNot(CelulaNumero(10)));
      expect(const CelulaTexto('10'), isNot(CelulaMoeda(10)));
    });
  });

  group('TabelaExportacao', () {
    test('linha com nº de colunas diferente do cabeçalho → ArgumentError', () {
      expect(
        () => TabelaExportacao(
          nome: 'Plantões',
          colunas: const ['Data', 'Valor'],
          linhas: [
            [CelulaData(DateTime(2026, 10, 5))],
          ],
        ),
        throwsArgumentError,
      );
    });

    test('total com nº de colunas diferente → ArgumentError', () {
      expect(
        () => TabelaExportacao(
          nome: 'Plantões',
          colunas: const ['Data', 'Valor'],
          linhas: const [],
          total: [CelulaMoeda(0)],
        ),
        throwsArgumentError,
      );
    });

    test('tabela vazia é válida (só cabeçalho)', () {
      final t = TabelaExportacao(
        nome: 'Despesas',
        colunas: const ['Data', 'Categoria', 'Descrição', 'Valor'],
        linhas: const [],
      );
      expect(t.linhas, isEmpty);
      expect(t.total, isNull);
    });

    test('nome de aba inválido no Excel → ArgumentError', () {
      for (final nome in ['', 'a/b', 'a:b', 'x' * 32]) {
        expect(
          () => TabelaExportacao(
            nome: nome,
            colunas: const ['A'],
            linhas: const [],
          ),
          throwsArgumentError,
          reason: nome,
        );
      }
    });
  });
}
