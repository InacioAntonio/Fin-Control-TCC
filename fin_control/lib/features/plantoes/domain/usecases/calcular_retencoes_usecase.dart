import 'package:fin_control/features/plantoes/domain/entities/vinculo.dart';

class ResultadoRetencoes {
  final double valorBruto;
  final double retencaoIss;
  final double retencaoIr;
  final double retencaoInss;
  final double retencaoOutras;
  final double retencaoTotal;
  final double valorLiquido;

  const ResultadoRetencoes({
    required this.valorBruto,
    required this.retencaoIss,
    required this.retencaoIr,
    required this.retencaoInss,
    required this.retencaoOutras,
    required this.retencaoTotal,
    required this.valorLiquido,
  });
}

/// Calcula o detalhamento de retenções tributárias esperadas com base no vínculo contratual.
class CalcularRetencoesUseCase {
  const CalcularRetencoesUseCase();

  ResultadoRetencoes call({
    required double valorBruto,
    required Vinculo? vinculo,
  }) {
    if (vinculo == null || valorBruto <= 0) {
      return ResultadoRetencoes(
        valorBruto: valorBruto,
        retencaoIss: 0,
        retencaoIr: 0,
        retencaoInss: 0,
        retencaoOutras: 0,
        retencaoTotal: 0,
        valorLiquido: valorBruto,
      );
    }

    final iss = _round(valorBruto * (vinculo.aliquotaIss / 100));
    final ir = _round(valorBruto * (vinculo.aliquotaIr / 100));
    final inss = _round(valorBruto * (vinculo.aliquotaInss / 100));
    final outras = _round(valorBruto * (vinculo.aliquotaOutras / 100));
    final total = _round(iss + ir + inss + outras);
    final liquido = _round(valorBruto - total);

    return ResultadoRetencoes(
      valorBruto: valorBruto,
      retencaoIss: iss,
      retencaoIr: ir,
      retencaoInss: inss,
      retencaoOutras: outras,
      retencaoTotal: total,
      valorLiquido: liquido,
    );
  }

  double _round(double valor) {
    return double.parse(valor.toStringAsFixed(2));
  }
}
