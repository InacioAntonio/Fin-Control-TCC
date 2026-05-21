class ResumoFinanceiroEntity {
  final double totalPendente;
  final double totalDespesasMes;
  final double totalPlantoesMes;
  final int quantidadeDespesas;
  final int quantidadePlantoes;
  final String? categoriaMaiorDespesa;
  final double? valorMaiorDespesa;

  const ResumoFinanceiroEntity({
    required this.totalPendente,
    required this.totalDespesasMes,
    required this.totalPlantoesMes,
    required this.quantidadeDespesas,
    required this.quantidadePlantoes,
    this.categoriaMaiorDespesa,
    this.valorMaiorDespesa,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResumoFinanceiroEntity &&
          runtimeType == other.runtimeType &&
          totalPendente == other.totalPendente &&
          totalDespesasMes == other.totalDespesasMes &&
          totalPlantoesMes == other.totalPlantoesMes &&
          quantidadeDespesas == other.quantidadeDespesas &&
          quantidadePlantoes == other.quantidadePlantoes &&
          categoriaMaiorDespesa == other.categoriaMaiorDespesa &&
          valorMaiorDespesa == other.valorMaiorDespesa;

  @override
  int get hashCode => Object.hash(
    totalPendente,
    totalDespesasMes,
    totalPlantoesMes,
    quantidadeDespesas,
    quantidadePlantoes,
    categoriaMaiorDespesa,
    valorMaiorDespesa,
  );
}
