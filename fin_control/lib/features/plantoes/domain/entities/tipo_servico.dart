class TipoServico {
  final String id;
  final String usuarioId;
  final String nome;
  final String? local;
  final double valorServico;
  final double valorDesconto;

  const TipoServico({
    required this.id,
    required this.usuarioId,
    required this.nome,
    this.local,
    required this.valorServico,
    this.valorDesconto = 0.0,
  });
}
