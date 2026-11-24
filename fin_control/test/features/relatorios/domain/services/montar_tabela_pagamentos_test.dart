import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_pagamentos.dart';
import 'package:flutter_test/flutter_test.dart';

const _uti = TipoServico(
  id: 'uti',
  usuarioId: 'u',
  nome: 'UTI Walfredo 12h',
  valorServico: 1500,
);
const _ps = TipoServico(
  id: 'ps',
  usuarioId: 'u',
  nome: 'PS Clóvis',
  valorServico: 2400,
);

Servico _plantao(String id, TipoServico tipo, DateTime data) => Servico(
  id: id,
  usuarioId: 'u',
  tipo: tipo,
  data: data,
  valorHora: 100,
  quantidade: 12,
  valorRecebidoReal: 0,
  status: StatusServico.pendente,
);

Recebimento _pag(
  String id,
  String servicoId, {
  double valor = 1000,
  double glosa = 0,
  SituacaoGlosa? situacao,
  String? motivo,
  DateTime? pagoEm,
  DateTime? competencia,
  String? nf,
  String? obs,
  String? tipoNome,
}) => Recebimento(
  id: id,
  servicoId: servicoId,
  valorRecebido: valor,
  valorGlosa: glosa,
  situacaoGlosa: situacao,
  motivoGlosa: motivo,
  dataPagamento: pagoEm,
  competencia: competencia ?? DateTime(2026, 10),
  notaFiscal: nf,
  observacoes: obs,
  tipoServicoNome: tipoNome,
);

final _plantoes = [
  _plantao('A', _uti, DateTime(2026, 10, 5)),
  _plantao('B', _ps, DateTime(2026, 10, 12)),
];

FiltroExportacao _filtro({
  DateTime? de,
  DateTime? ate,
  Map<String, String> servicos = const {},
  bool soComGlosa = false,
}) => FiltroExportacao(
  relatorio: TipoRelatorio.pagamentos,
  mesInicial: de ?? DateTime(2026, 10),
  mesFinal: ate ?? de ?? DateTime(2026, 10),
  formato: FormatoArquivo.xlsx,
  servicos: servicos,
  soComGlosa: soComGlosa,
);

double _moeda(CelulaExportacao c) => (c as CelulaMoeda).valor;

void main() {
  test('cabeçalho exatamente como na spec', () {
    expect(colunasPagamentos, [
      'Data do pagamento',
      'Competência',
      'Data do plantão',
      'Serviço (local)',
      'Valor recebido',
      'Glosa',
      'Situação da glosa',
      'Motivo da glosa',
      'Nota fiscal',
      'Observações',
    ]);
  });

  group('Melhor caso', () {
    test('linha completa com glosa contestada', () {
      final t = montarTabelaPagamentos(
        [
          _pag(
            'r1',
            'B',
            valor: 2000,
            glosa: 400,
            situacao: SituacaoGlosa.contestada,
            motivo: 'Assinatura conferida',
            pagoEm: DateTime(2026, 11, 10),
            nf: 'NF 77',
            obs: 'Parcela 1',
          ),
        ],
        _plantoes,
        _filtro(),
      );

      expect(t.nome, 'Pagamentos');
      expect(t.linhas.single, [
        CelulaData(DateTime(2026, 11, 10)),
        CelulaCompetencia(DateTime(2026, 10)),
        CelulaData(DateTime(2026, 10, 12)),
        const CelulaTexto('PS Clóvis'),
        CelulaMoeda(2000),
        CelulaMoeda(400),
        const CelulaTexto('Contestada'),
        const CelulaTexto('Assinatura conferida'),
        const CelulaTexto('NF 77'),
        const CelulaTexto('Parcela 1'),
      ]);
    });

    test('pagamento em partes: uma linha por lançamento, Total soma tudo', () {
      final t = montarTabelaPagamentos(
        [
          _pag('r2', 'A', valor: 400, pagoEm: DateTime(2026, 10, 25)),
          _pag('r1', 'A', valor: 500, pagoEm: DateTime(2026, 10, 20)),
          _pag(
            'r3',
            'B',
            valor: 1800,
            glosa: 100,
            situacao: SituacaoGlosa.reconhecida,
            pagoEm: DateTime(2026, 10, 28),
          ),
        ],
        _plantoes,
        _filtro(),
      );

      expect(t.linhas.map((l) => _moeda(l[4])), [500, 400, 1800]); // por data
      expect(t.total, [
        const CelulaTexto('Total'),
        const CelulaVazia(),
        const CelulaVazia(),
        const CelulaVazia(),
        CelulaMoeda(2700),
        CelulaMoeda(100),
        const CelulaVazia(),
        const CelulaVazia(),
        const CelulaVazia(),
        const CelulaVazia(),
      ]);
      expect(t.linhas[2][6], const CelulaTexto('Reconhecida'));
    });
  });

  group('Filtros', () {
    final todos = [
      _pag('r1', 'A', glosa: 0),
      _pag('r2', 'B', glosa: 50, situacao: SituacaoGlosa.reconhecida),
    ];

    test('serviço: segue o plantão do lançamento', () {
      final t = montarTabelaPagamentos(
        todos,
        _plantoes,
        _filtro(servicos: {'ps': 'PS'}),
      );
      expect(t.linhas.single[3], const CelulaTexto('PS Clóvis'));
    });

    test('só com glosa', () {
      final t = montarTabelaPagamentos(
        todos,
        _plantoes,
        _filtro(soComGlosa: true),
      );
      expect(t.linhas.single[5], CelulaMoeda(50));
    });

    test(
      'competência fora do período fica de fora (data do pagamento não importa)',
      () {
        final t = montarTabelaPagamentos(
          [
            _pag(
              'set',
              'A',
              competencia: DateTime(2026, 9),
              pagoEm: DateTime(2026, 10, 2),
            ),
            _pag(
              'out',
              'A',
              competencia: DateTime(2026, 10),
              pagoEm: DateTime(2026, 11, 2),
            ),
          ],
          _plantoes,
          _filtro(),
        );
        expect(t.linhas.single[1], CelulaCompetencia(DateTime(2026, 10)));
      },
    );
  });

  group('Dados sujos', () {
    test('sem glosa: situação vazia, mesmo se veio preenchida', () {
      final t = montarTabelaPagamentos(
        [_pag('r', 'A', glosa: 0, situacao: SituacaoGlosa.contestada)],
        _plantoes,
        _filtro(),
      );
      expect(t.linhas.single[6], const CelulaVazia());
    });

    test('sem data de pagamento: célula vazia, ordenado pela competência', () {
      final t = montarTabelaPagamentos([_pag('r', 'A')], _plantoes, _filtro());
      expect(t.linhas.single[0], const CelulaVazia());
      expect(t.linhas.single[1], CelulaCompetencia(DateTime(2026, 10)));
    });

    test('plantão não encontrado: usa o nome do serviço do lançamento', () {
      final t = montarTabelaPagamentos(
        [_pag('r', 'sumiu', tipoNome: 'Clínica X')],
        _plantoes,
        _filtro(),
      );
      expect(t.linhas.single[2], const CelulaVazia());
      expect(t.linhas.single[3], const CelulaTexto('Clínica X'));
    });

    test('plantão não encontrado sai quando há filtro de serviço', () {
      final t = montarTabelaPagamentos(
        [_pag('r', 'sumiu')],
        _plantoes,
        _filtro(servicos: {'uti': 'UTI'}),
      );
      expect(t.linhas, isEmpty);
    });

    test('mês sem pagamentos: só cabeçalho e Total zerado', () {
      final t = montarTabelaPagamentos(const [], _plantoes, _filtro());
      expect(t.linhas, isEmpty);
      expect(t.total![4], CelulaMoeda(0));
    });
  });
}
