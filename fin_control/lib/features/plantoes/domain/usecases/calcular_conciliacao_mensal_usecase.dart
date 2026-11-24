import 'package:fin_control/features/plantoes/domain/entities/conciliacao_mensal.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

/// Consolida todos os plantões de uma competência (mês/ano) e calcula
/// os totais de horas, valor bruto, retenções e valor líquido previsto.
class CalcularConciliacaoMensalUseCase {
  const CalcularConciliacaoMensalUseCase();

  ConciliacaoMensal call({
    required String usuarioId,
    required String hospitalId,
    required DateTime competencia,
    required List<Servico> plantoesDoMes,
    double? depositoRecebido,
    String? espelhoPontoUrl,
    String? demonstrativoUrl,
    String? observacoes,
  }) {
    int totalPlantoes = 0;
    double totalHoras = 0.0;
    double totalPrevistoBruto = 0.0;
    double totalRetencoes = 0.0;
    double totalPrevistoLiquido = 0.0;

    for (final plantao in plantoesDoMes) {
      totalPlantoes++;
      totalHoras += plantao.quantidade;
      totalPrevistoBruto += plantao.valorBrutoPrevisto;
      totalRetencoes += plantao.retencaoTotal;
      totalPrevistoLiquido += plantao.valorLiquidoPrevisto;
    }

    double diferenca = 0.0;
    StatusConciliacao status = StatusConciliacao.aberta;

    if (depositoRecebido != null) {
      diferenca = _round(totalPrevistoLiquido - depositoRecebido);
      if (diferenca.abs() <= 0.01) {
        status = StatusConciliacao.paga;
      } else {
        status = StatusConciliacao.divergente;
      }
    } else if (espelhoPontoUrl != null && espelhoPontoUrl.isNotEmpty) {
      status = StatusConciliacao.conferida;
    }

    return ConciliacaoMensal(
      id: '',
      usuarioId: usuarioId,
      hospitalId: hospitalId,
      competencia: DateTime(competencia.year, competencia.month, 1),
      totalPlantoes: totalPlantoes,
      totalHoras: _round(totalHoras),
      totalPrevistoBruto: _round(totalPrevistoBruto),
      totalRetencoes: _round(totalRetencoes),
      totalPrevistoLiquido: _round(totalPrevistoLiquido),
      depositoRecebido: depositoRecebido,
      diferenca: diferenca,
      status: status,
      espelhoPontoUrl: espelhoPontoUrl,
      demonstrativoUrl: demonstrativoUrl,
      observacoes: observacoes,
    );
  }

  double _round(double valor) {
    return double.parse(valor.toStringAsFixed(2));
  }
}
