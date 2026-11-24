import 'package:fin_control/features/financeiro_dashboard/domain/entities/resultado_mensal.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';

class CategoriaValor {
  final String nome;
  final double valor;
  final int corHex;

  const CategoriaValor({
    required this.nome,
    required this.valor,
    required this.corHex,
  });
}

class DashboardData {
  final double totalReceitas;
  final double totalDespesas;
  final List<CategoriaValor> despesasPorCategoria;
  final List<CategoriaValor> receitasPorHospital;

  /// Metas do mês, na ordem de criação. Cada meta é independente das outras e
  /// é comparada com a economia total do mês.
  final List<MetaEconomia> metas;

  const DashboardData({
    required this.totalReceitas,
    required this.totalDespesas,
    required this.despesasPorCategoria,
    required this.receitasPorHospital,
    this.metas = const [],
  });

  double get saldo =>
      ResultadoMensal.saldoDe(recebido: totalReceitas, despesas: totalDespesas);
}
