enum MetaStatus { atingida, alerta, noCaminho }

class MetaEconomia {
  final String id;
  final String usuarioId;
  final int mes;
  final int ano;
  final double valorMeta;
  final int percentualAlerta;
  final String nome;

  const MetaEconomia({
    required this.id,
    required this.usuarioId,
    required this.mes,
    required this.ano,
    required this.valorMeta,
    required this.percentualAlerta,
    required this.nome,
  });

  double percentualAtingido(double economiaAtual) {
    if (valorMeta <= 0) return 0.0;
    return ((economiaAtual / valorMeta) * 100).clamp(0.0, 100.0);
  }

  MetaStatus statusAlerta(double economiaAtual) {
    final pct = percentualAtingido(economiaAtual);
    if (pct >= 100) return MetaStatus.atingida;
    if (pct >= percentualAlerta) return MetaStatus.alerta;
    return MetaStatus.noCaminho;
  }
}
