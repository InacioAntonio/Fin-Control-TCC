class Hospital {
  final String id;
  final String usuarioId;
  final String nome;
  final String? cnpj;
  final String? contatoFaturamento;
  final int prazoPagamentoDias;
  final int diaFechamento;
  final DateTime? createdAt;

  const Hospital({
    required this.id,
    required this.usuarioId,
    required this.nome,
    this.cnpj,
    this.contatoFaturamento,
    this.prazoPagamentoDias = 30,
    this.diaFechamento = 25,
    this.createdAt,
  });

  Hospital copyWith({
    String? id,
    String? usuarioId,
    String? nome,
    String? cnpj,
    String? contatoFaturamento,
    int? prazoPagamentoDias,
    int? diaFechamento,
    DateTime? createdAt,
  }) {
    return Hospital(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      nome: nome ?? this.nome,
      cnpj: cnpj ?? this.cnpj,
      contatoFaturamento: contatoFaturamento ?? this.contatoFaturamento,
      prazoPagamentoDias: prazoPagamentoDias ?? this.prazoPagamentoDias,
      diaFechamento: diaFechamento ?? this.diaFechamento,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
