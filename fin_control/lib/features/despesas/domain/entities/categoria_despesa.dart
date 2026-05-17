class CategoriaDespesa {
  final String id;
  final String nome;
  final String? corHex;

  const CategoriaDespesa({
    required this.id,
    required this.nome,
    this.corHex,
  });
}
