class CategoriaDespesa {
  final String id;
  final String usuarioId;
  final String nome;

  const CategoriaDespesa({
    required this.id,
    required this.usuarioId,
    required this.nome,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoriaDespesa &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
