import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_balanco.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_pagamentos.dart';
import 'package:flutter_test/flutter_test.dart';

const _uti = TipoServico(
  id: 'uti',
  usuarioId: 'u',
  nome: 'UTI',
  valorServico: 1500,
);
const _cat = CategoriaDespesa(id: 'c', nome: 'Combustível');

Servico _p(
  String id,
  DateTime data,
  double esperado, {
  StatusServico status = StatusServico.pendente,
  DateTime? comp,
}) => Servico(
  id: id,
  usuarioId: 'u',
  tipo: _uti,
  data: data,
  mesCompetencia: comp,
  valorHora: esperado,
  quantidade: 1,
  valorRecebidoReal: 0,
  status: status,
);

Recebimento _r(String servicoId, double valor, DateTime comp) => Recebimento(
  id: '$servicoId$valor',
  servicoId: servicoId,
  valorRecebido: valor,
  competencia: comp,
);

Despesa _d(double valor, DateTime data) => Despesa(
  id: '$valor$data',
  usuarioId: 'u',
  categoria: _cat,
  descricao: 'x',
  valor: valor,
  data: data,
);

FiltroExportacao _filtro(DateTime de, [DateTime? ate]) => FiltroExportacao(
  relatorio: TipoRelatorio.balanco,
  mesInicial: de,
  mesFinal: ate ?? de,
  formato: FormatoArquivo.xlsx,
);

double _moeda(CelulaExportacao c) => (c as CelulaMoeda).valor;

/// Exemplo da spec (out/2026), com valores redondos, mais novembro.
final _plantoes = [
  _p('A', DateTime(2026, 10, 5), 1500, status: StatusServico.pago),
  _p('B', DateTime(2026, 10, 12), 2400, status: StatusServico.pago),
  _p('C', DateTime(2026, 10, 19), 1500),
  _p('X', DateTime(2026, 10, 8), 999, status: StatusServico.cancelado),
  _p('V', DateTime(2026, 9, 30), 700, comp: DateTime(2026, 11)),
  _p('N', DateTime(2026, 11, 3), 1000),
];
final _recebimentos = [
  _r('A', 1500, DateTime(2026, 10)),
  _r('B', 2000, DateTime(2026, 10)),
  _r('N', 300, DateTime(2026, 11)),
];
final _despesas = [
  _d(400, DateTime(2026, 10, 2)),
  _d(800, DateTime(2026, 10, 10)),
  _d(100, DateTime(2026, 11, 15)),
];

TabelaExportacao _balanco(FiltroExportacao f) => montarTabelaBalanco(
  plantoes: _plantoes,
  despesas: _despesas,
  recebimentos: _recebimentos,
  filtro: f,
);

void main() {
  test('cabeçalho exatamente como na spec', () {
    expect(colunasBalanco, [
      'Mês (competência)',
      'Previsto',
      'Recebido',
      'Despesas',
      'Saldo',
    ]);
  });

  test(
    'melhor caso (spec): out/2026 recebido 3.500, despesas 1.200, saldo 2.300',
    () {
      final t = _balanco(_filtro(DateTime(2026, 10)));

      expect(t.nome, 'Balanço');
      expect(t.linhas.single, [
        CelulaCompetencia(DateTime(2026, 10)),
        CelulaMoeda(5400), // sem o cancelado
        CelulaMoeda(3500),
        CelulaMoeda(1200),
        CelulaMoeda(2300),
      ]);
    },
  );

  test('intervalo: uma linha por mês e Total = soma dos meses', () {
    final t = _balanco(_filtro(DateTime(2026, 10), DateTime(2026, 11)));

    expect(t.linhas.map((l) => l[0]), [
      CelulaCompetencia(DateTime(2026, 10)),
      CelulaCompetencia(DateTime(2026, 11)),
    ]);
    // Novembro: N (1.000) + V (700, competência ≠ data).
    expect(t.linhas[1].skip(1).map(_moeda), [1700, 300, 100, 200]);
    expect(t.total!.skip(1).map(_moeda), [7100, 3800, 1300, 2500]);
  });

  test('mês sem nada aparece zerado (não some do balanço)', () {
    final t = _balanco(_filtro(DateTime(2026, 12)));
    expect(t.linhas.single.skip(1).map(_moeda), [0, 0, 0, 0]);
  });

  test('saldo negativo continua número negativo', () {
    final t = montarTabelaBalanco(
      plantoes: const [],
      despesas: [_d(250, DateTime(2026, 10, 1))],
      recebimentos: const [],
      filtro: _filtro(DateTime(2026, 10)),
    );
    expect(t.linhas.single[4], CelulaMoeda(-250));
  });

  group('Invariantes (RN-05)', () {
    test('cada mês == ResultadoMensal usado por Relatórios', () {
      final t = _balanco(_filtro(DateTime(2026, 10), DateTime(2026, 11)));
      for (final (i, mes) in [DateTime(2026, 10), DateTime(2026, 11)].indexed) {
        final esperado = ResultadoMensal.calcular(
          plantoesDoMes: _plantoes.where((p) => p.pertenceAoMes(mes)).toList(),
          despesasDoMes: _despesas
              .where((d) => d.data.month == mes.month)
              .toList(),
          recebimentosDoMes: _recebimentos
              .where((r) => r.competencia.month == mes.month)
              .toList(),
        );
        expect(_moeda(t.linhas[i][1]), esperado.totalPrevisto);
        expect(_moeda(t.linhas[i][2]), esperado.totalRecebido);
        expect(_moeda(t.linhas[i][3]), esperado.totalDespesas);
        expect(_moeda(t.linhas[i][4]), esperado.saldo);
      }
    });

    test('Recebido do mês == Σ Valor recebido do relatório Pagamentos', () {
      final f = _filtro(DateTime(2026, 10));
      final balanco = _balanco(f);
      final pagamentos = montarTabelaPagamentos(_recebimentos, _plantoes, f);
      expect(_moeda(balanco.linhas.single[2]), _moeda(pagamentos.total![4]));
    });
  });
}
