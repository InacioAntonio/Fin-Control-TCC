import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class CalcularStatusRecebimentoUseCase {
  const CalcularStatusRecebimentoUseCase();

  StatusServico call({
    required Servico servico,
    required double valorRecebido,
    required double glosa,
    DateTime? hoje,
  }) {
    final diferenca = servico.valorLiquidoPrevisto - glosa - valorRecebido;

    if (diferenca.abs() <= 0.01) return StatusServico.pago;
    if (diferenca < -0.01) return StatusServico.pago; // overpayment → pago
    if (valorRecebido > 0) return StatusServico.pagoParcial;

    final dataReferencia = hoje ?? DateTime.now();
    final estaAtrasado = servico.data.isBefore(
      DateTime(dataReferencia.year, dataReferencia.month, dataReferencia.day),
    );
    return estaAtrasado ? StatusServico.atrasado : StatusServico.pendente;
  }
}
