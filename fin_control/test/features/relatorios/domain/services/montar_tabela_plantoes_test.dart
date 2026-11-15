import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/totais_plantoes.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:flutter_test/flutter_test.dart';

const _uti = TipoServico(
  id: 'uti',
  usuarioId: 'u1',
  nome: 'UTI Walfredo 12h',
  valorServico: 1500,
);
const _ps = TipoServico(
  id: 'ps',
  usuarioId: 'u1',
  nome: 'PS Clóvis',
  valorServico: 2400,
);

Servico _plantao(
  String id, {
  TipoServico tipo = _uti,
  required DateTime data,
  DateTime? competencia,
  double horas = 12,
  double valorHora = 125,
  double recebido = 0,
  double glosa = 0,
  double contestada = 0,
  StatusServico status = StatusServico.pendente,
  TipoPlantao? tipoPlantao = TipoPlantao.diurno,
  OrigemPlantao? origem = OrigemPlantao.fixo,
  String? notaFiscal,
  String? observacoes,
}) => Servico(
  id: id,
  usuarioId: 'u1',
  tipo: tipo,
  data: data,
  mesCompetencia: competencia,
  valorHora: valorHora,
  quantidade: horas,
  valorRecebidoReal: recebido,
  glosa: glosa,
  glosaContestada: contestada,
  status: status,
  tipoPlantao: tipoPlantao,
  origemPlantao: origem,
  notaFiscal: notaFiscal,
  observacoes: observacoes,
);

/// Exemplo da spec (seção 11), com valores redondos.
/// A: UTI 12h × 125 = 1.500, pago 1.500.
/// B: PS 24h × 100 = 2.400, pago 2.000 + glosa 400 reconhecida.
/// C: UTI 12h × 125 = 1.500, pendente.
final _a = _plantao(
  'A',
  data: DateTime(2026, 10, 5),
  recebido: 1500,
  status: StatusServico.pago,
  notaFiscal: 'NF 123',
);
final _b = _plantao(
  'B',
  tipo: _ps,
  data: DateTime(2026, 10, 12),
  horas: 24,
  valorHora: 100,
  recebido: 2000,
  glosa: 400,
  status: StatusServico.pago,
  tipoPlantao: TipoPlantao.noturno,
  origem: OrigemPlantao.extra,
);
final _c = _plantao('C', data: DateTime(2026, 10, 19));

FiltroExportacao _filtro({
  DateTime? de,
  DateTime? ate,
  Map<String, String> servicos = const {},
  FiltroStatusPlantao status = FiltroStatusPlantao.todos,
}) => FiltroExportacao(
  relatorio: TipoRelatorio.plantoes,
  mesInicial: de ?? DateTime(2026, 10),
  mesFinal: ate ?? de ?? DateTime(2026, 10),
  formato: FormatoArquivo.xlsx,
  servicos: servicos,
  status: status,
);

List<String> _ids(TabelaExportacao t) => [
  for (final l in t.linhas) (l[0] as CelulaData).valor.day.toString(),
];

double _moeda(CelulaExportacao c) => (c as CelulaMoeda).valor;

/// Índices das colunas (contrato da spec, seção 8).
const _iHoras = 5, _iEsperado = 6, _iRecebido = 7, _iGlosa = 8;
const _iContestada = 9, _iAberto = 10;

void main() {
  group('Contrato de colunas e tipos', () {
    test('cabeçalho exatamente como na spec', () {
      expect(colunasPlantoes, [
        'Data',
        'Competência',
        'Serviço (local)',
        'Tipo de plantão',
        'Origem',
        'Horas',
        'Valor esperado',
        'Recebido',
        'Glosa reconhecida',
        'Glosa contestada',
        'Em aberto',
        'Status',
        'Nota fiscal',
        'Observações',
      ]);
    });

    test('cada coluna tem o tipo certo em todas as linhas', () {
      final dirty = _plantao(
        'D',
        data: DateTime(2026, 10, 25),
        tipoPlantao: null,
        origem: null,
      );
      final t = montarTabelaPlantoes([_a, _b, _c, dirty], _filtro());

      bool textoOuVazia(CelulaExportacao c) =>
          c is CelulaTexto || c is CelulaVazia;
      final contrato = <bool Function(CelulaExportacao)>[
        (c) => c is CelulaData,
        (c) => c is CelulaCompetencia,
        (c) => c is CelulaTexto,
        textoOuVazia,
        textoOuVazia,
        (c) => c is CelulaNumero,
        (c) => c is CelulaMoeda,
        (c) => c is CelulaMoeda,
        (c) => c is CelulaMoeda,
        (c) => c is CelulaMoeda,
        (c) => c is CelulaMoeda,
        (c) => c is CelulaTexto,
        textoOuVazia,
        textoOuVazia,
      ];
      for (final linha in t.linhas) {
        for (var i = 0; i < contrato.length; i++) {
          expect(
            contrato[i](linha[i]),
            isTrue,
            reason: '${colunasPlantoes[i]}: ${linha[i]}',
          );
        }
      }
    });
  });

  group('Melhor caso', () {
    test('mês completo: linhas em ordem de data, células exatas', () {
      final t = montarTabelaPlantoes([_c, _a, _b], _filtro());

      expect(t.nome, 'Plantões');
      expect(_ids(t), ['5', '12', '19']);
      expect(t.linhas.first, [
        CelulaData(DateTime(2026, 10, 5)),
        CelulaCompetencia(DateTime(2026, 10)),
        const CelulaTexto('UTI Walfredo 12h'),
        const CelulaTexto('Diurno'),
        const CelulaTexto('Fixo'),
        CelulaNumero(12),
        CelulaMoeda(1500),
        CelulaMoeda(1500),
        CelulaMoeda(0),
        CelulaMoeda(0),
        CelulaMoeda(0),
        const CelulaTexto('PAGO'),
        const CelulaTexto('NF 123'),
        const CelulaVazia(),
      ]);
      expect(t.linhas[1][3], const CelulaTexto('Noturno'));
      expect(t.linhas[1][4], const CelulaTexto('Extra / Coringa'));
      expect(t.linhas[2][11], const CelulaTexto('PENDENTE'));
    });

    test('linha Total soma exatamente as colunas exibidas', () {
      final t = montarTabelaPlantoes([_a, _b, _c], _filtro());

      expect(t.total, [
        const CelulaTexto('Total'),
        const CelulaVazia(),
        const CelulaVazia(),
        const CelulaVazia(),
        const CelulaVazia(),
        CelulaNumero(48),
        CelulaMoeda(5400),
        CelulaMoeda(3500),
        CelulaMoeda(400),
        CelulaMoeda(0),
        CelulaMoeda(1500),
        const CelulaVazia(),
        const CelulaVazia(),
        const CelulaVazia(),
      ]);
      for (final i in [
        _iEsperado,
        _iRecebido,
        _iGlosa,
        _iContestada,
        _iAberto,
      ]) {
        final somaColuna = t.linhas.fold(0.0, (s, l) => s + _moeda(l[i]));
        expect(
          CelulaMoeda(somaColuna),
          t.total![i],
          reason: colunasPlantoes[i],
        );
      }
    });

    test('invariante: Valor esperado e Em aberto batem com TotaisPlantoes', () {
      final plantoes = [_a, _b, _c];
      final t = montarTabelaPlantoes(plantoes, _filtro());
      final totais = TotaisPlantoes.calcular(plantoes);

      expect(_moeda(t.total![_iEsperado]), totais.previsto);
      expect(_moeda(t.total![_iAberto]), totais.aReceber);
    });
  });

  group('Filtros', () {
    test('serviço "UTI" + status "A receber" → só C (cenário da spec)', () {
      final t = montarTabelaPlantoes(
        [_a, _b, _c],
        _filtro(
          servicos: {'uti': 'UTI Walfredo 12h'},
          status: FiltroStatusPlantao.aReceber,
        ),
      );
      expect(_ids(t), ['19']);
      expect(t.total![_iAberto], CelulaMoeda(1500));
    });

    test('Recebidos → PAGO e PARCIAL', () {
      final parcial = _plantao(
        'P',
        data: DateTime(2026, 10, 20),
        recebido: 1000,
        status: StatusServico.pagoParcial,
      );
      final t = montarTabelaPlantoes([
        _a,
        _b,
        _c,
        parcial,
      ], _filtro(status: FiltroStatusPlantao.recebidos));
      expect(_ids(t), ['5', '12', '20']);
    });

    test('Divergentes → só glosa contestada', () {
      final div = _plantao(
        'D',
        data: DateTime(2026, 10, 22),
        recebido: 1400,
        contestada: 100,
        status: StatusServico.divergente,
      );
      final t = montarTabelaPlantoes([
        _a,
        _b,
        _c,
        div,
      ], _filtro(status: FiltroStatusPlantao.divergentes));
      expect(_ids(t), ['22']);
      expect(t.linhas.single[_iContestada], CelulaMoeda(100));
      expect(t.linhas.single[_iAberto], CelulaMoeda(100));
    });

    test('vários serviços selecionados', () {
      final t = montarTabelaPlantoes([
        _a,
        _b,
        _c,
      ], _filtro(servicos: {'uti': 'UTI', 'ps': 'PS'}));
      expect(t.linhas, hasLength(3));
    });
  });

  group('Bordas', () {
    test(
      'competência ≠ data: plantão de 30/09 com comp. 10/2026 sai em outubro',
      () {
        final virada = _plantao(
          'V',
          data: DateTime(2026, 9, 30),
          competencia: DateTime(2026, 10),
        );
        final out = montarTabelaPlantoes([virada], _filtro());
        expect(out.linhas.single[0], CelulaData(DateTime(2026, 9, 30)));
        expect(out.linhas.single[1], CelulaCompetencia(DateTime(2026, 10)));

        final set = montarTabelaPlantoes([
          virada,
        ], _filtro(de: DateTime(2026, 9)));
        expect(set.linhas, isEmpty);
      },
    );

    test('intervalo com virada de ano exclui o que está fora', () {
      final plantoes = [
        _plantao('out', data: DateTime(2026, 10, 31)),
        _plantao('nov', data: DateTime(2026, 11, 1)),
        _plantao('jan', data: DateTime(2027, 1, 15)),
        _plantao('fev', data: DateTime(2027, 2, 28)),
        _plantao('mar', data: DateTime(2027, 3, 1)),
      ];
      final t = montarTabelaPlantoes(
        plantoes,
        _filtro(de: DateTime(2026, 11), ate: DateTime(2027, 2)),
      );
      expect(t.linhas.map((l) => (l[0] as CelulaData).valor), [
        DateTime(2026, 11, 1),
        DateTime(2027, 1, 15),
        DateTime(2027, 2, 28),
      ]);
    });

    test('mês sem plantões: só cabeçalho e Total zerado', () {
      final t = montarTabelaPlantoes([_a], _filtro(de: DateTime(2026, 11)));
      expect(t.linhas, isEmpty);
      expect(t.total![0], const CelulaTexto('Total'));
      expect(t.total![_iHoras], CelulaNumero(0));
      expect(t.total![_iEsperado], CelulaMoeda(0));
    });

    test('mesmo dia: desempata pelo nome do serviço', () {
      final dia = DateTime(2026, 10, 5);
      final t = montarTabelaPlantoes([
        _plantao('1', data: dia),
        _plantao('2', tipo: _ps, data: dia),
      ], _filtro());
      expect(t.linhas.map((l) => l[2]), [
        const CelulaTexto('PS Clóvis'),
        const CelulaTexto('UTI Walfredo 12h'),
      ]);
    });
  });

  group('Cancelados (RN-06)', () {
    final cancelado = _plantao(
      'X',
      data: DateTime(2026, 10, 8),
      status: StatusServico.cancelado,
    );

    test('aparece em "Todos", mas fica fora do Total', () {
      final t = montarTabelaPlantoes([_a, cancelado], _filtro());
      expect(_ids(t), ['5', '8']);
      expect(t.linhas[1][11], const CelulaTexto('CANCELADO'));
      expect(t.total![0], const CelulaTexto('Total (sem cancelados)'));
      expect(t.total![_iEsperado], CelulaMoeda(1500));
      expect(t.total![_iHoras], CelulaNumero(12));
    });

    test('não aparece em "A receber"', () {
      final t = montarTabelaPlantoes([
        cancelado,
      ], _filtro(status: FiltroStatusPlantao.aReceber));
      expect(t.linhas, isEmpty);
    });
  });

  group('Dados sujos', () {
    test('opcionais nulos viram célula vazia', () {
      final t = montarTabelaPlantoes([
        _plantao(
          'S',
          data: DateTime(2026, 10, 1),
          tipoPlantao: null,
          origem: null,
        ),
      ], _filtro());
      final l = t.linhas.single;
      expect(l[3], const CelulaVazia());
      expect(l[4], const CelulaVazia());
      expect(l[12], const CelulaVazia());
      expect(l[13], const CelulaVazia());
    });

    test('texto com ; aspas, quebra de linha, acento e emoji é preservado', () {
      const obs = 'Clínica "São Lucas"; ala B\nplantão 🩺';
      final t = montarTabelaPlantoes([
        _plantao('S', data: DateTime(2026, 10, 1), observacoes: obs),
      ], _filtro());
      expect(t.linhas.single[13], const CelulaTexto(obs));
    });

    test(
      'texto que parece fórmula continua texto no domínio (escape é do CSV)',
      () {
        final t = montarTabelaPlantoes([
          _plantao(
            'S',
            data: DateTime(2026, 10, 1),
            observacoes: '=SOMA(A1:A9)',
          ),
        ], _filtro());
        expect(t.linhas.single[13], const CelulaTexto('=SOMA(A1:A9)'));
      },
    );

    test('centavos não acumulam erro de ponto flutuante', () {
      final t = montarTabelaPlantoes([
        _plantao('1', data: DateTime(2026, 10, 1), horas: 1, valorHora: 0.1),
        _plantao('2', data: DateTime(2026, 10, 2), horas: 1, valorHora: 0.2),
      ], _filtro());
      expect(_moeda(t.total![_iEsperado]), 0.3);
    });

    test('data em UTC é exibida no dia local', () {
      final utc = DateTime.utc(2026, 10, 5, 12);
      final t = montarTabelaPlantoes([_plantao('U', data: utc)], _filtro());
      final local = utc.toLocal();
      expect(
        t.linhas.single[0],
        CelulaData(DateTime(local.year, local.month, local.day)),
      );
    });
  });
}
