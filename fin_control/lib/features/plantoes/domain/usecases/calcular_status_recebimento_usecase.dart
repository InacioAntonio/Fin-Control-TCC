import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class CalcularStatusRecebimentoUseCase {
  const CalcularStatusRecebimentoUseCase();

  StatusServico call({
    required Servico servico,
    required double valorRecebido,
    required double glosa,
    DateTime? hoje,
  }) {
    final dataReferencia = hoje ?? DateTime.now();

    if (valorRecebido > 0) {
      final diferenca = servico.valorLiquidoPrevisto - glosa - valorRecebido;
      if (diferenca.abs() <= 0.01) return StatusServico.pago;
      if (diferenca > 0.01) return StatusServico.pagoParcial;
      return StatusServico.pago; // overpayment → pago
    }

    // valorRecebido == 0 (com ou sem glosa)
    final dataVencimento = servico.data.add(const Duration(days: 30));
    if (dataVencimento.isBefore(dataReferencia)) return StatusServico.atrasado;
    return StatusServico.pendente;
  }
}
