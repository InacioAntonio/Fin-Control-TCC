import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class ResultadoCalculoStatus {
  final StatusServico status;
  final double diferenca;

  const ResultadoCalculoStatus({required this.status, required this.diferenca});
}

class CalcularStatusRecebimentoUseCase {
  const CalcularStatusRecebimentoUseCase();

  ResultadoCalculoStatus call({
    required Servico servico,
    required double valorRecebido,
    required double glosa,
    DateTime? hoje,
  }) {
    final dataReferencia = hoje ?? DateTime.now();

    if (valorRecebido > 0) {
      // A glosa não "fecha" a conta: se houve glosa ou o valor recebido ficou
      // abaixo do esperado, existe perda a auditar (PAGO_PARCIAL → Divergências).
      final perda = servico.valorLiquidoPrevisto - valorRecebido;
      if (glosa > 0.01 || perda > 0.01) {
        return ResultadoCalculoStatus(
          status: StatusServico.pagoParcial,
          diferenca: perda > 0.01 ? perda : 0,
        );
      }
      // recebido >= esperado e sem glosa
      return const ResultadoCalculoStatus(
        status: StatusServico.pago,
        diferenca: 0,
      );
    }

    // valorRecebido == 0 (com ou sem glosa)
    final atrasado =
        Servico.calcularStatusEfetivo(
          StatusServico.pendente,
          servico.data,
          hoje: dataReferencia,
        ) ==
        StatusServico.atrasado;
    if (atrasado) {
      return const ResultadoCalculoStatus(
        status: StatusServico.atrasado,
        diferenca: 0,
      );
    }
    return const ResultadoCalculoStatus(
      status: StatusServico.pendente,
      diferenca: 0,
    );
  }
}
