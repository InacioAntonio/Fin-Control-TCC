import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

/// Fonte única dos totais de uma lista de plantões (docs/RULES.md, R2).
///
/// Não filtra por mês: quem chama passa a lista já recortada (um mês, todos os
/// meses, resultado de busca...). Home, Histórico e [ResultadoMensal] usam esta
/// classe em vez de somar valores por conta própria.
class TotaisPlantoes {
  /// Σ [Servico.saldoAberto] dos plantões com [Servico.aReceber]: inclui o
  /// que falta de um pagamento parcial e a glosa contestada (RN-03).
  final double aReceber;

  /// Quantidade de plantões com [Servico.aReceber].
  final int quantidadeAReceber;

  /// Σ `valorRecebidoReal` dos plantões com [Servico.foiRecebido].
  final double recebido;

  /// Quantidade de plantões com [Servico.foiRecebido].
  final int quantidadeRecebidos;

  /// Σ `valorEsperado` dos plantões não cancelados.
  final double previsto;

  /// Quantidade de plantões não cancelados.
  final int quantidade;

  const TotaisPlantoes({
    required this.aReceber,
    required this.quantidadeAReceber,
    required this.recebido,
    required this.quantidadeRecebidos,
    required this.previsto,
    required this.quantidade,
  });

  static const zero = TotaisPlantoes(
    aReceber: 0,
    quantidadeAReceber: 0,
    recebido: 0,
    quantidadeRecebidos: 0,
    previsto: 0,
    quantidade: 0,
  );

  factory TotaisPlantoes.calcular(Iterable<Servico> plantoes) {
    var aReceber = 0.0;
    var qtdAReceber = 0;
    var recebido = 0.0;
    var qtdRecebidos = 0;
    var previsto = 0.0;
    var quantidade = 0;

    for (final p in plantoes) {
      // Plantão cancelado não é trabalho nem receita.
      if (p.status == StatusServico.cancelado) continue;
      previsto += p.valorEsperado;
      quantidade++;
      if (p.aReceber) {
        aReceber += p.saldoAberto;
        qtdAReceber++;
      }
      if (p.foiRecebido) {
        recebido += p.valorRecebidoReal;
        qtdRecebidos++;
      }
    }

    return TotaisPlantoes(
      aReceber: aReceber,
      quantidadeAReceber: qtdAReceber,
      recebido: recebido,
      quantidadeRecebidos: qtdRecebidos,
      previsto: previsto,
      quantidade: quantidade,
    );
  }
}
