class ResumoFinanceiroEntity {
  final double saldoMes;
  final double saldoPendente;
  final double totalDespesasMes;

  /// Previsto (valorEsperado) dos plantões do mês, sem cancelados.
  final double totalPlantoesMes;

  /// Recebido (valorRecebidoReal) dos plantões do mês.
  final double totalRecebidoMes;
  final int quantidadeDespesas;
  final int quantidadePlantoes;

  /// Plantões ainda a receber (todos os meses): base do card de saldo pendente.
  final int quantidadePendentes;
  final String? categoriaMaiorDespesa;
  final double? valorMaiorDespesa;

  const ResumoFinanceiroEntity({
    required this.saldoMes,
    required this.saldoPendente,
    required this.totalDespesasMes,
    required this.totalPlantoesMes,
    this.totalRecebidoMes = 0.0,
    required this.quantidadeDespesas,
    required this.quantidadePlantoes,
    required this.quantidadePendentes,
    this.categoriaMaiorDespesa,
    this.valorMaiorDespesa,
  });

  const ResumoFinanceiroEntity.empty()
    : saldoMes = 0.0,
      saldoPendente = 0.0,
      totalDespesasMes = 0.0,
      totalPlantoesMes = 0.0,
      totalRecebidoMes = 0.0,
      quantidadeDespesas = 0,
      quantidadePlantoes = 0,
      quantidadePendentes = 0,
      categoriaMaiorDespesa = null,
      valorMaiorDespesa = null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResumoFinanceiroEntity &&
          runtimeType == other.runtimeType &&
          saldoMes == other.saldoMes &&
          saldoPendente == other.saldoPendente &&
          totalDespesasMes == other.totalDespesasMes &&
          totalPlantoesMes == other.totalPlantoesMes &&
          totalRecebidoMes == other.totalRecebidoMes &&
          quantidadePendentes == other.quantidadePendentes &&
          quantidadeDespesas == other.quantidadeDespesas &&
          quantidadePlantoes == other.quantidadePlantoes &&
          categoriaMaiorDespesa == other.categoriaMaiorDespesa &&
          valorMaiorDespesa == other.valorMaiorDespesa;

  @override
  int get hashCode => Object.hash(
    saldoMes,
    saldoPendente,
    totalDespesasMes,
    totalPlantoesMes,
    totalRecebidoMes,
    quantidadeDespesas,
    quantidadePlantoes,
    quantidadePendentes,
    categoriaMaiorDespesa,
    valorMaiorDespesa,
  );
}
