import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';

/// Contrato das colunas do relatório Balanço mensal (spec, seção 8).
const colunasBalanco = [
  'Mês (competência)',
  'Previsto',
  'Recebido',
  'Despesas',
  'Saldo',
];

/// Uma linha por mês do período, calculada por [ResultadoMensal] (a mesma
/// regra de Home, Financeiro e Relatórios, ADR-0005). Total = soma dos meses.
TabelaExportacao montarTabelaBalanco({
  required Iterable<Servico> plantoes,
  required Iterable<Despesa> despesas,
  required Iterable<Recebimento> recebimentos,
  required FiltroExportacao filtro,
}) {
  bool mesmoMes(DateTime data, DateTime mes) {
    final local = data.isUtc ? data.toLocal() : data;
    return local.year == mes.year && local.month == mes.month;
  }

  final resultados = [
    for (final mes in filtro.meses)
      (
        mes,
        ResultadoMensal.calcular(
          plantoesDoMes: plantoes.where((p) => p.pertenceAoMes(mes)).toList(),
          despesasDoMes: despesas.where((d) => mesmoMes(d.data, mes)).toList(),
          recebimentosDoMes: recebimentos
              .where((r) => mesmoMes(r.competencia, mes))
              .toList(),
        ),
      ),
  ];

  double soma(double Function(ResultadoMensal) campo) =>
      resultados.fold(0.0, (total, r) => total + campo(r.$2));

  return TabelaExportacao(
    nome: 'Balanço',
    colunas: colunasBalanco,
    linhas: [
      for (final (mes, r) in resultados)
        [
          CelulaCompetencia(mes),
          CelulaMoeda(r.totalPrevisto),
          CelulaMoeda(r.totalRecebido),
          CelulaMoeda(r.totalDespesas),
          CelulaMoeda(r.saldo),
        ],
    ],
    total: [
      const CelulaTexto('Total'),
      CelulaMoeda(soma((r) => r.totalPrevisto)),
      CelulaMoeda(soma((r) => r.totalRecebido)),
      CelulaMoeda(soma((r) => r.totalDespesas)),
      CelulaMoeda(soma((r) => r.saldo)),
    ],
  );
}
