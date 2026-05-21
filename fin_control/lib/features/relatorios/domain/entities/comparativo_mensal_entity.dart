class ComparativoMensalEntity {
  final List<MesComparativo> meses;
  final double variacaoPercentualDespesas;
  final double variacaoPercentualPlantoes;

  const ComparativoMensalEntity({
    required this.meses,
    required this.variacaoPercentualDespesas,
    required this.variacaoPercentualPlantoes,
  });

  double get saldoTotal => meses.fold(0, (sum, m) => sum + m.saldo);
}

class MesComparativo {
  final DateTime mes;
  final double totalDespesas;
  final double totalPlantoes;
  final int quantidadeDespesas;
  final int quantidadePlantoes;

  const MesComparativo({
    required this.mes,
    required this.totalDespesas,
    required this.totalPlantoes,
    required this.quantidadeDespesas,
    required this.quantidadePlantoes,
  });

  double get saldo => totalPlantoes - totalDespesas;
}
