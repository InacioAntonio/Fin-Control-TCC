import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

/// Soma das colunas de valor dos relatórios Plantões e Por serviço, sem os
/// cancelados (RN-06). Fonte única: o Total de Plantões e as linhas de Por
/// serviço usam esta conta, então sempre batem entre si.
///
/// "Recebido" é o recebido de cada plantão (soma dos lançamentos), inclusive
/// dos divergentes; difere de `TotaisPlantoes.recebido`, que só conta PAGO e
/// PARCIAL. Previsto e Em aberto batem com `TotaisPlantoes`.
class SomaPlantoes {
  final int quantidade;
  final double horas;
  final double previsto;
  final double recebido;
  final double glosaReconhecida;
  final double glosaContestada;
  final double emAberto;

  const SomaPlantoes._({
    required this.quantidade,
    required this.horas,
    required this.previsto,
    required this.recebido,
    required this.glosaReconhecida,
    required this.glosaContestada,
    required this.emAberto,
  });

  factory SomaPlantoes.calcular(Iterable<Servico> plantoes) {
    final validos = plantoes.where((p) => p.status != StatusServico.cancelado);
    double soma(double Function(Servico) campo) =>
        validos.fold(0.0, (total, p) => total + campo(p));

    return SomaPlantoes._(
      quantidade: validos.length,
      horas: (soma((p) => p.quantidade) * 100).round() / 100,
      previsto: soma((p) => p.valorEsperado),
      recebido: soma((p) => p.valorRecebidoReal),
      glosaReconhecida: soma((p) => p.glosa),
      glosaContestada: soma((p) => p.glosaContestada),
      emAberto: soma((p) => p.saldoAberto),
    );
  }
}
