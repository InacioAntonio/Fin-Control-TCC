class RelatorioDespesasEntity {
  final DateTime mes;
  final double total;
  final int quantidade;
  final Map<String, double> porCategoria;
  final List<ItemDespesaRelatorio> itens;

  const RelatorioDespesasEntity({
    required this.mes,
    required this.total,
    required this.quantidade,
    required this.porCategoria,
    required this.itens,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RelatorioDespesasEntity &&
          runtimeType == other.runtimeType &&
          mes == other.mes &&
          total == other.total &&
          quantidade == other.quantidade;

  @override
  int get hashCode => Object.hash(mes, total, quantidade);
}

class ItemDespesaRelatorio {
  final String id;
  final String descricao;
  final String categoria;
  final double valor;
  final DateTime data;

  const ItemDespesaRelatorio({
    required this.id,
    required this.descricao,
    required this.categoria,
    required this.valor,
    required this.data,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemDespesaRelatorio &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          valor == other.valor;

  @override
  int get hashCode => Object.hash(id, valor);
}
