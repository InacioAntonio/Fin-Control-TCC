import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/totais_despesas.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/totais_plantoes.dart';

const _coresFatias = [
  0xFF4C6EF5,
  0xFFFF6B6B,
  0xFF51CF66,
  0xFFFF922B,
  0xFFA855F7,
  0xFF20C997,
  0xFFE64980,
  0xFF74C0FC,
  0xFFFFD43B,
  0xFF868E96,
];

/// Fonte única da verdade do resultado financeiro de um mês (ADR-0005).
///
/// - **Recebido:** soma de `valorRecebidoReal` dos plantões PAGO e PAGO_PARCIAL.
/// - **Mês:** competência quando informada, senão a data do plantão
///   (`Servico.pertenceAoMes`).
/// - **Saldo/economia:** recebido − despesas.
///
/// Home, Financeiro, Relatórios e metas devem consumir este cálculo em vez de
/// reimplementar a regra.
class ResultadoMensal {
  final double totalRecebido;

  /// Valor **previsto** (`valorEsperado`) dos plantões do mês, sem cancelados.
  final double totalPrevisto;

  /// Quantidade de plantões do mês, sem cancelados.
  final int quantidadePlantoes;
  final double totalDespesas;
  final List<CategoriaValor> recebidoPorTipo;
  final List<CategoriaValor> despesasPorCategoria;

  const ResultadoMensal({
    required this.totalRecebido,
    required this.totalPrevisto,
    required this.quantidadePlantoes,
    required this.totalDespesas,
    required this.recebidoPorTipo,
    required this.despesasPorCategoria,
  });

  double get saldo => saldoDe(recebido: totalRecebido, despesas: totalDespesas);

  /// Regra do saldo (ADR-0005) para telas que já têm os dois totais.
  static double saldoDe({required double recebido, required double despesas}) =>
      recebido - despesas;

  /// [plantoesDoMes] e [despesasDoMes] já devem estar filtrados para o mês.
  factory ResultadoMensal.calcular({
    required List<Servico> plantoesDoMes,
    required List<Despesa> despesasDoMes,
  }) {
    // Plantão cancelado não é trabalho nem receita do mês.
    final validos = plantoesDoMes
        .where((p) => p.status != StatusServico.cancelado)
        .toList();
    final recebidos = validos.where((p) => p.foiRecebido).toList();
    final totais = TotaisPlantoes.calcular(validos);

    return ResultadoMensal(
      totalRecebido: totais.recebido,
      totalPrevisto: totais.previsto,
      quantidadePlantoes: totais.quantidade,
      totalDespesas: TotaisDespesas.calcular(despesasDoMes).total,
      recebidoPorTipo: _agrupar(
        recebidos,
        nome: (p) => p.tipo.nome.isEmpty ? 'Outro' : p.tipo.nome,
        valor: (p) => p.valorRecebidoReal,
      ),
      despesasPorCategoria: _agrupar(
        despesasDoMes,
        nome: (d) => d.categoria.nome.isEmpty ? 'Outro' : d.categoria.nome,
        valor: (d) => d.valor,
      ),
    );
  }

  static List<CategoriaValor> _agrupar<T>(
    List<T> itens, {
    required String Function(T) nome,
    required double Function(T) valor,
  }) {
    final mapa = <String, double>{};
    for (final item in itens) {
      final chave = nome(item);
      mapa[chave] = (mapa[chave] ?? 0) + valor(item);
    }
    final entradas = mapa.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entradas.indexed
        .map(
          (e) => CategoriaValor(
            nome: e.$2.key,
            valor: e.$2.value,
            corHex: _coresFatias[e.$1 % _coresFatias.length],
          ),
        )
        .toList();
  }
}
