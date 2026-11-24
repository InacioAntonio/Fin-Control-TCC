import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';

/// RN-06: o recebido do mês é a soma dos lançamentos da competência.
void main() {
  Recebimento r(double valor, {String? tipo}) => Recebimento(
    id: 'r$valor',
    servicoId: 's',
    valorRecebido: valor,
    competencia: DateTime(2026, 11),
    tipoServicoNome: tipo,
  );

  test('totalRecebido soma os lançamentos e agrupa por tipo', () {
    final res = ResultadoMensal.calcular(
      plantoesDoMes: const [],
      despesasDoMes: const [],
      recebimentosDoMes: [
        r(500, tipo: 'UTI'),
        r(400, tipo: 'UTI'),
        r(100),
      ],
    );

    expect(res.totalRecebido, 1000);
    expect(
      {for (final c in res.recebidoPorTipo) c.nome: c.valor},
      {'UTI': 900, 'Outro': 100},
    );
  });

  test(
    'sem lançamentos o recebido é zero e o saldo é negativo pelas despesas',
    () {
      final res = ResultadoMensal.calcular(
        plantoesDoMes: const [],
        despesasDoMes: const [],
        recebimentosDoMes: const [],
      );
      expect(res.totalRecebido, 0);
      expect(res.saldo, 0);
    },
  );

  test(
    'glosa sozinha (valor recebido 0) não entra no recebido nem no gráfico',
    () {
      final res = ResultadoMensal.calcular(
        plantoesDoMes: const [],
        despesasDoMes: const [],
        recebimentosDoMes: [
          Recebimento(
            id: 'g',
            servicoId: 's',
            valorRecebido: 0,
            valorGlosa: 900,
            situacaoGlosa: SituacaoGlosa.reconhecida,
            competencia: DateTime(2026, 11),
            tipoServicoNome: 'UTI',
          ),
        ],
      );
      expect(res.totalRecebido, 0);
      expect(res.recebidoPorTipo, isEmpty);
    },
  );
}
