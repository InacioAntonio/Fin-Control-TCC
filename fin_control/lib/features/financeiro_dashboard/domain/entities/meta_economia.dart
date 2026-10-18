import 'package:fin_control/features/financeiro_dashboard/domain/utils/meta_economia_utils.dart';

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
    return MetaEconomiaUtils.calcularPercentual(
      valorMeta: valorMeta,
      economiaAtual: economiaAtual,
    );
  }

  MetaStatus statusAlerta(double economiaAtual) {
    final pct = percentualAtingido(economiaAtual);
    if (pct >= MetaEconomiaUtils.percentualMaximo) return MetaStatus.atingida;
    if (pct >= percentualAlerta) return MetaStatus.alerta;
    return MetaStatus.noCaminho;
  }
}
