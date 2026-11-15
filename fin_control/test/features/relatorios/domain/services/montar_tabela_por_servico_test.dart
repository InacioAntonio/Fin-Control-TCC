import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/totais_plantoes.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_por_servico.dart';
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
const _clinica = TipoServico(
  id: 'cl',
  usuarioId: 'u',
  nome: 'Clínica São Lucas',
  valorServico: 900,
);

Servico _p(
  String id,
  TipoServico tipo,
  DateTime data, {
  double horas = 12,
  double valorHora = 125,
  double recebido = 0,
  double glosa = 0,
  double contestada = 0,
  StatusServico status = StatusServico.pendente,
  DateTime? comp,
}) => Servico(
  id: id,
  usuarioId: 'u',
  tipo: tipo,
  data: data,
  mesCompetencia: comp,
  valorHora: valorHora,
  quantidade: horas,
  valorRecebidoReal: recebido,
  glosa: glosa,
  glosaContestada: contestada,
  status: status,
);

/// Exemplo da spec (seção 11), com valores redondos.
final _plantoes = [
  _p(
    'A',
    _uti,
    DateTime(2026, 10, 5),
    recebido: 1500,
    status: StatusServico.pago,
  ),
  _p(
    'B',
    _ps,
    DateTime(2026, 10, 12),
    horas: 24,
    valorHora: 100,
    recebido: 2000,
    glosa: 400,
    status: StatusServico.pago,
  ),
  _p('C', _uti, DateTime(2026, 10, 19)),
];

FiltroExportacao _filtro({DateTime? de, DateTime? ate}) => FiltroExportacao(
  relatorio: TipoRelatorio.porServico,
  mesInicial: de ?? DateTime(2026, 10),
  mesFinal: ate ?? de ?? DateTime(2026, 10),
  formato: FormatoArquivo.xlsx,
);

double _moeda(CelulaExportacao c) => (c as CelulaMoeda).valor;

void main() {
  test('cabeçalho exatamente como na spec', () {
    expect(colunasPorServico, [
      'Serviço (local)',
      'Plantões',
      'Horas',
      'Previsto',
      'Recebido',
      'Glosa reconhecida',
      'Glosa contestada',
      'Em aberto',
    ]);
  });

  test(
    'cenário da spec: uma linha por serviço, do maior previsto ao menor',
    () {
      final t = montarTabelaPorServico(_plantoes, _filtro());

      expect(t.nome, 'Por serviço');
      expect(t.linhas, [
        [
          const CelulaTexto('UTI Walfredo 12h'),
          CelulaNumero(2),
          CelulaNumero(24),
          CelulaMoeda(3000),
          CelulaMoeda(1500),
          CelulaMoeda(0),
          CelulaMoeda(0),
          CelulaMoeda(1500),
        ],
        [
          const CelulaTexto('PS Clóvis'),
          CelulaNumero(1),
          CelulaNumero(24),
          CelulaMoeda(2400),
          CelulaMoeda(2000),
          CelulaMoeda(400),
          CelulaMoeda(0),
          CelulaMoeda(0),
        ],
      ]);
      expect(t.total, [
        const CelulaTexto('Total'),
        CelulaNumero(3),
        CelulaNumero(48),
        CelulaMoeda(5400),
        CelulaMoeda(3500),
        CelulaMoeda(400),
        CelulaMoeda(0),
        CelulaMoeda(1500),
      ]);
    },
  );

  test('previsto empatado: desempata pelo nome', () {
    final t = montarTabelaPorServico([
      _p('1', _uti, DateTime(2026, 10, 1)),
      _p('2', _clinica, DateTime(2026, 10, 2)),
    ], _filtro());
    expect(t.linhas.map((l) => l[0]), [
      const CelulaTexto('Clínica São Lucas'),
      const CelulaTexto('UTI Walfredo 12h'),
    ]);
  });

  group('Invariantes', () {
    test('Total == Total do relatório Plantões no mesmo período', () {
      final comCancelado = [
        ..._plantoes,
        _p('X', _ps, DateTime(2026, 10, 8), status: StatusServico.cancelado),
        _p(
          'D',
          _clinica,
          DateTime(2026, 10, 22),
          recebido: 1400,
          contestada: 100,
          status: StatusServico.divergente,
        ),
      ];
      final porServico = montarTabelaPorServico(comCancelado, _filtro());
      final plantoes = montarTabelaPlantoes(
        comCancelado,
        FiltroExportacao(
          relatorio: TipoRelatorio.plantoes,
          mesInicial: DateTime(2026, 10),
          mesFinal: DateTime(2026, 10),
          formato: FormatoArquivo.xlsx,
        ),
      );
      // Horas, Previsto, Recebido, Glosas, Em aberto: colunas 2..7 aqui,
      // 5..10 no relatório Plantões.
      for (var i = 0; i < 6; i++) {
        expect(
          porServico.total![2 + i],
          plantoes.total![5 + i],
          reason: 'coluna ${2 + i}',
        );
      }
    });

    test('Σ linhas == Total, e Previsto/Em aberto == TotaisPlantoes', () {
      final t = montarTabelaPorServico(_plantoes, _filtro());
      for (final i in [3, 4, 5, 6, 7]) {
        final soma = t.linhas.fold(0.0, (s, l) => s + _moeda(l[i]));
        expect(CelulaMoeda(soma), t.total![i], reason: colunasPorServico[i]);
      }
      final totais = TotaisPlantoes.calcular(_plantoes);
      expect(_moeda(t.total![3]), totais.previsto);
      expect(_moeda(t.total![7]), totais.aReceber);
    });
  });

  group('Bordas e pior caso', () {
    test('cancelado não conta nem cria linha', () {
      final t = montarTabelaPorServico([
        _p(
          'X',
          _clinica,
          DateTime(2026, 10, 1),
          status: StatusServico.cancelado,
        ),
      ], _filtro());
      expect(t.linhas, isEmpty);
      expect(t.total![1], CelulaNumero(0));
    });

    test('competência ≠ data: conta no mês da competência', () {
      final t = montarTabelaPorServico([
        _p('V', _uti, DateTime(2026, 9, 30), comp: DateTime(2026, 10)),
      ], _filtro());
      expect(t.linhas.single[1], CelulaNumero(1));
      expect(
        montarTabelaPorServico(
          _plantoes,
          _filtro(de: DateTime(2026, 9)),
        ).linhas,
        isEmpty,
      );
    });

    test('mesmo serviço em vários meses do intervalo vira uma linha só', () {
      final t = montarTabelaPorServico([
        _p('1', _uti, DateTime(2026, 10, 5)),
        _p('2', _uti, DateTime(2026, 11, 5)),
      ], _filtro(ate: DateTime(2026, 11)));
      expect(t.linhas.single[1], CelulaNumero(2));
    });

    test('horas quebradas e centavos', () {
      final t = montarTabelaPorServico([
        _p('1', _uti, DateTime(2026, 10, 1), horas: 6.5, valorHora: 0.1),
        _p('2', _uti, DateTime(2026, 10, 2), horas: 6, valorHora: 0.2),
      ], _filtro());
      expect(t.linhas.single[2], CelulaNumero(12.5));
      expect(t.linhas.single[3], CelulaMoeda(1.85));
    });

    test('período sem plantões: só cabeçalho e Total zerado', () {
      final t = montarTabelaPorServico(const [], _filtro());
      expect(t.linhas, isEmpty);
      expect(t.total![3], CelulaMoeda(0));
    });
  });
}
