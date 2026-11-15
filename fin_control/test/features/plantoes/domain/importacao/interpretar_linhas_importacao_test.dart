import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/services/interpretar_linhas_importacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:flutter_test/flutter_test.dart';

const _uti = TipoServico(
  id: 'uti',
  usuarioId: 'u1',
  nome: 'UTI Walfredo',
  valorServico: 125,
);

Servico _plantao(DateTime data, {TipoPlantao? turno, StatusServico? status}) =>
    Servico(
      id: 'p-${data.day}',
      usuarioId: 'u1',
      tipo: _uti,
      data: data,
      valorHora: 125,
      quantidade: 12,
      valorRecebidoReal: 0,
      status: status ?? StatusServico.pendente,
      tipoPlantao: turno,
    );

/// Cabeçalho mínimo + linhas no formato [Data, Serviço, Valor, ...extras].
PreviaImportacao _ler(
  List<List<Object?>> linhas, {
  List<Object?> cabecalho = const ['Data', 'Serviço (local)', 'Valor esperado'],
  List<TipoServico> servicos = const [_uti],
  List<Servico> plantoes = const [],
}) => interpretarLinhasImportacao(
  nomeArquivo: 'plantoes.xlsx',
  linhas: [cabecalho, ...linhas],
  servicos: servicos,
  plantoes: plantoes,
);

LinhaImportacao _uma(
  List<Object?> linha, {
  List<Object?> cabecalho = const ['Data', 'Serviço (local)', 'Valor esperado'],
  List<Servico> plantoes = const [],
}) => _ler([linha], cabecalho: cabecalho, plantoes: plantoes).linhas.single;

void main() {
  group('melhor caso', () {
    test('linha do relatório exportado entra completa', () {
      final linha = _uma(
        [
          DateTime(2026, 10, 12),
          DateTime(2026, 10),
          'UTI Walfredo',
          'Noturno',
          'Fixo',
          24,
          2400.0,
          2000.0,
          400.0,
          0.0,
          0.0,
          'PAGO',
          '123',
          'Troca com Dra. Ana',
        ],
        cabecalho: colunasPlantoes,
      );
      expect(linha.situacao, SituacaoLinha.nova);
      expect(linha.data, DateTime(2026, 10, 12));
      expect(linha.competencia, DateTime(2026, 10));
      expect(linha.servicoExistente, _uti);
      expect(linha.tipoPlantao, TipoPlantao.noturno);
      expect(linha.origem, OrigemPlantao.fixo);
      expect(linha.horas, 24);
      expect(linha.valorEsperado, 2400);
      expect(linha.valorHora, 100);
      expect(linha.recebido, 2000);
      expect(linha.glosaReconhecida, 400);
      expect(linha.cancelado, isFalse);
      expect(linha.notaFiscal, '123');
      expect(linha.observacoes, 'Troca com Dra. Ana');
      expect(linha.erros, isEmpty);
      expect(linha.avisos, isEmpty);
    });

    test('resumo da revisão: quantidade, soma prevista e serviços novos', () {
      final previa = _ler([
        ['01/10/2026', 'UTI Walfredo', '1.500,00'],
        ['02/10/2026', 'Plantão UTI 12h', '1.200,00'],
        ['03/10/2026', 'Sobreaviso Cirúrgico', '800,00'],
        ['04/10/2026', 'plantão uti 12H', '1.200,00'],
        ['', 'UTI Walfredo', '1.500,00'], // sem data
      ]);
      final selecao = previa.selecionar({});
      expect(selecao.quantidade, 4);
      expect(selecao.somaPrevista, 4700);
      expect(selecao.servicosNovos, ['Plantão UTI 12h', 'Sobreaviso Cirúrgico']);
      expect(selecao.ficamDeFora, 1);
      expect(previa.comErro, 1);
    });
  });

  group('RN-01 obrigatórias', () {
    test('sem data', () {
      final l = _uma([null, 'UTI Walfredo', 1500]);
      expect(l.situacao, SituacaoLinha.erro);
      expect(l.erros, ['Informe a data do plantão']);
    });

    test('sem serviço', () {
      expect(_uma(['01/10/2026', '', 1500]).erros, [
        'Informe o serviço (local)',
      ]);
    });

    test('sem valor esperado e com zero', () {
      expect(_uma(['01/10/2026', 'UTI Walfredo', null]).erros, [
        'Informe o valor esperado',
      ]);
      expect(_uma(['01/10/2026', 'UTI Walfredo', '0,00']).erros, [
        'O valor esperado deve ser maior que 0,00',
      ]);
    });

    test('o número da linha é o do Excel (cabeçalho = 1)', () {
      final previa = _ler([
        ['01/10/2026', 'UTI Walfredo', 1500],
        [null, null, null],
        [null, 'UTI Walfredo', 1500],
      ]);
      expect(previa.linhas.map((l) => l.numero), [2, 4]);
    });
  });

  group('RN-02 horas', () {
    test('vazia = 12; valor/hora = esperado ÷ horas', () {
      final l = _uma(['01/10/2026', 'UTI Walfredo', '1.500,00']);
      expect(l.horas, 12);
      expect(l.valorHora, 125);
    });

    test('zero ou negativa é erro', () {
      const cab = ['Data', 'Serviço (local)', 'Valor esperado', 'Horas'];
      expect(
        _uma(['01/10/2026', 'UTI Walfredo', 1500, 0], cabecalho: cab).erros,
        ['As horas devem ser maiores que 0'],
      );
      expect(
        _uma(['01/10/2026', 'UTI Walfredo', 1500, '-6'], cabecalho: cab).erros,
        ['Horas não pode ser negativo'],
      );
    });

    test('"12h" é lido como 12', () {
      const cab = ['Data', 'Serviço (local)', 'Valor esperado', 'Horas'];
      expect(
        _uma(['01/10/2026', 'UTI Walfredo', 1500, '12h'], cabecalho: cab).horas,
        12,
      );
    });
  });

  group('RN-03 competência', () {
    const cab = ['Data', 'Serviço (local)', 'Valor esperado', 'Competência'];

    test('MM/AAAA muda o mês do plantão', () {
      final l = _uma([
        '30/09/2026',
        'UTI Walfredo',
        1500,
        '10/2026',
      ], cabecalho: cab);
      expect(l.competencia, DateTime(2026, 10));
      expect(l.mesReferencia, DateTime(2026, 10));
    });

    test('vazia = mês da data', () {
      final l = _uma(['30/09/2026', 'UTI Walfredo', 1500, ''], cabecalho: cab);
      expect(l.competencia, isNull);
      expect(l.mesReferencia, DateTime(2026, 9));
    });

    test('ilegível vira aviso, não erro', () {
      final l = _uma([
        '30/09/2026',
        'UTI Walfredo',
        1500,
        'outubro',
      ], cabecalho: cab);
      expect(l.situacao, SituacaoLinha.nova);
      expect(l.avisos.single, contains('não reconhecida'));
    });
  });

  group('RN-04 serviço', () {
    test('casa sem maiúsculas, acentos e espaços extras', () {
      final l = _uma(['01/10/2026', '  uti   WALFRÊDO ', 1500]);
      expect(l.servicoExistente, _uti);
    });

    test('nome desconhecido fica sem serviço existente', () {
      expect(
        _uma(['01/10/2026', 'Clínica São Lucas', 1500]).servicoExistente,
        isNull,
      );
    });
  });

  group('RN-05 duplicado', () {
    test('mesmo serviço e dia de um plantão já cadastrado', () {
      final l = _uma(
        ['12/10/2026', 'UTI Walfredo', 1500],
        plantoes: [_plantao(DateTime(2026, 10, 12))],
      );
      expect(l.situacao, SituacaoLinha.duplicada);
    });

    test('turno diferente não é duplicado (diurno × noturno)', () {
      const cab = ['Data', 'Serviço (local)', 'Valor esperado', 'Turno'];
      final l = _uma(
        ['12/10/2026', 'UTI Walfredo', 1500, 'Noturno'],
        cabecalho: cab,
        plantoes: [_plantao(DateTime(2026, 10, 12), turno: TipoPlantao.diurno)],
      );
      expect(l.situacao, SituacaoLinha.nova);
    });

    test('plantão cancelado não conta', () {
      final l = _uma(
        ['12/10/2026', 'UTI Walfredo', 1500],
        plantoes: [
          _plantao(DateTime(2026, 10, 12), status: StatusServico.cancelado),
        ],
      );
      expect(l.situacao, SituacaoLinha.nova);
    });

    test('a planilha repete a mesma combinação: a segunda é duplicada', () {
      final previa = _ler([
        ['12/10/2026', 'Clínica Nova', 1500],
        ['12/10/2026', 'clinica nova', 1500],
      ]);
      expect(previa.linhas.map((l) => l.situacao), [
        SituacaoLinha.nova,
        SituacaoLinha.duplicada,
      ]);
    });

    test('duplicada fica de fora até ser marcada', () {
      final previa = _ler(
        [
          ['12/10/2026', 'UTI Walfredo', 1500],
        ],
        plantoes: [_plantao(DateTime(2026, 10, 12))],
      );
      expect(previa.selecionar({}).quantidade, 0);
      expect(previa.selecionar({2}).quantidade, 1);
      expect(previa.selecionar({2}).somaPrevista, 1500);
    });
  });

  group('RN-07 status', () {
    const cab = ['Data', 'Serviço (local)', 'Valor esperado', 'Status'];

    test('CANCELADO entra cancelado e fora da soma prevista', () {
      final previa = _ler(
        [
          ['01/10/2026', 'UTI Walfredo', 1500, 'cancelado'],
          ['02/10/2026', 'UTI Walfredo', 1000, 'PAGO'],
        ],
        cabecalho: cab,
      );
      expect(previa.linhas.first.cancelado, isTrue);
      expect(previa.linhas.last.cancelado, isFalse);
      expect(previa.selecionar({}).somaPrevista, 1000);
    });
  });

  group('RN-09 tipo de plantão e origem', () {
    const cab = [
      'Data',
      'Serviço (local)',
      'Valor esperado',
      'Tipo de plantão',
      'Origem',
    ];

    test('rótulos do app, do banco e apelidos', () {
      final l = _uma([
        '01/10/2026',
        'UTI Walfredo',
        1500,
        'FIM_DE_SEMANA',
        'Cobertura / Troca',
      ], cabecalho: cab);
      expect(l.tipoPlantao, TipoPlantao.fimDeSemana);
      expect(l.origem, OrigemPlantao.troca);
      expect(
        _uma([
          '01/10/2026',
          'UTI Walfredo',
          1500,
          'noite',
          'extra',
        ], cabecalho: cab).tipoPlantao,
        TipoPlantao.noturno,
      );
    });

    test('desconhecido fica vazio com aviso', () {
      final l = _uma([
        '01/10/2026',
        'UTI Walfredo',
        1500,
        'Plantão de madrugada',
        '',
      ], cabecalho: cab);
      expect(l.situacao, SituacaoLinha.nova);
      expect(l.tipoPlantao, isNull);
      expect(l.avisos, [
        'Tipo de plantão "Plantão de madrugada" não reconhecido; ficou em branco',
      ]);
    });
  });

  group('RN-10 valores', () {
    test('formatos BR, EN e com R\$', () {
      for (final (texto, esperado) in [
        (r'R$ 1.450,00', 1450.0),
        ('1450,00', 1450.0),
        ('1450.00', 1450.0),
        ('1.450', 1450.0),
      ]) {
        expect(
          _uma(['01/10/2026', 'UTI Walfredo', texto]).valorEsperado,
          esperado,
          reason: texto,
        );
      }
    });

    test('ilegível e negativo são erro', () {
      expect(_uma(['01/10/2026', 'UTI Walfredo', 'abc']).erros, [
        'Valor esperado inválido: "abc"',
      ]);
      expect(_uma(['01/10/2026', 'UTI Walfredo', '-1.500,00']).erros, [
        'Valor esperado não pode ser negativo',
      ]);
      expect(_uma(['01/10/2026', 'UTI Walfredo', -1500]).erros, [
        'Valor esperado não pode ser negativo',
      ]);
    });
  });

  group('datas', () {
    test('DD/MM/AAAA, D/M/AA, AAAA-MM-DD, célula de data e série do Excel', () {
      for (final (celula, esperado) in <(Object, DateTime)>[
        ('05/10/2026', DateTime(2026, 10, 5)),
        ('5/10/26', DateTime(2026, 10, 5)),
        ('2026-10-05', DateTime(2026, 10, 5)),
        ('2026-10-05T00:00:00.000', DateTime(2026, 10, 5)),
        (DateTime(2026, 10, 5, 13, 30), DateTime(2026, 10, 5)),
        (46300, DateTime(2026, 10, 5)),
      ]) {
        expect(lerData(celula), esperado, reason: '$celula');
      }
    });

    test('data impossível ou texto é erro na linha', () {
      expect(lerData('31/02/2026'), isNull);
      expect(_uma(['amanhã', 'UTI Walfredo', 1500]).erros, [
        'Data inválida: "amanhã" (use DD/MM/AAAA)',
      ]);
    });
  });

  group('linhas ignoradas', () {
    test('Total e rodapé do arquivo exportado', () {
      final previa = _ler([
        ['01/10/2026', 'UTI Walfredo', 1500],
        ['Total', null, 1500],
        [null, null, null],
        ['Fin-Control · Relatório Plantões · out/2026', null, null],
        ['Gerado em 14/11/2026 10:00', null, null],
      ]);
      expect(previa.linhas, hasLength(1));
    });
  });

  group('pior caso', () {
    test('observação com CPF é erro (LGPD)', () {
      const cab = ['Data', 'Serviço (local)', 'Valor esperado', 'Observações'];
      final l = _uma([
        '01/10/2026',
        'UTI Walfredo',
        1500,
        'Paciente 123.456.789-09',
      ], cabecalho: cab);
      expect(l.situacao, SituacaoLinha.erro);
      expect(l.erros.single, contains('LGPD'));
    });

    test('vários erros na mesma linha aparecem todos', () {
      final l = _uma([null, '', 'abc']);
      expect(l.erros, hasLength(3));
    });

    test('só cabeçalho: nenhum plantão', () {
      expect(
        () => _ler([]),
        throwsA(
          isA<PlanilhaInvalida>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('nenhum plantão'),
          ),
        ),
      );
    });

    test('mais de 1.000 linhas', () {
      expect(
        () => _ler([
          for (var i = 0; i < 1001; i++) ['01/10/2026', 'UTI Walfredo', 1500],
        ]),
        throwsA(
          isA<PlanilhaInvalida>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('1.000'),
          ),
        ),
      );
    });

    test('linha mais curta que o cabeçalho não quebra', () {
      expect(_uma(['01/10/2026']).erros, [
        'Informe o serviço (local)',
        'Informe o valor esperado',
      ]);
    });
  });
}
