class RelatorioPlantoesEntity {
  final DateTime mes;

  /// Valor **previsto** dos plantões do mês (exclui cancelados).
  final double total;

  /// Valor efetivamente **recebido** (PAGO e PAGO_PARCIAL). Base do saldo
  /// (ADR-0005).
  final double totalRecebido;
  final int quantidade;
  final double horasTrabalhadas;
  final Map<String, double> porTipoServico;
  final List<ItemPlantaoRelatorio> itens;

  const RelatorioPlantoesEntity({
    required this.mes,
    required this.total,
    required this.totalRecebido,
    required this.quantidade,
    required this.horasTrabalhadas,
    required this.porTipoServico,
    required this.itens,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RelatorioPlantoesEntity &&
          runtimeType == other.runtimeType &&
          mes == other.mes &&
          total == other.total &&
          quantidade == other.quantidade;

  @override
  int get hashCode => Object.hash(mes, total, quantidade);
}

class ItemPlantaoRelatorio {
  final String id;
  final String tipoServico;
  final DateTime data;
  final double valor;
  final double quantidade;

  const ItemPlantaoRelatorio({
    required this.id,
    required this.tipoServico,
    required this.data,
    required this.valor,
    required this.quantidade,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemPlantaoRelatorio &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          valor == other.valor;

  @override
  int get hashCode => Object.hash(id, valor);
}
