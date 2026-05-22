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
  final MetaEconomia? meta;

  const DashboardData({
    required this.totalReceitas,
    required this.totalDespesas,
    required this.despesasPorCategoria,
    required this.receitasPorHospital,
    this.meta,
  });

  double get saldo => totalReceitas - totalDespesas;
}
