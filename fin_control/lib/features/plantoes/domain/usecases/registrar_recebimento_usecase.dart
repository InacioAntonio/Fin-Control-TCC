import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class RegistrarRecebimentoUseCase {
  Servico call(Servico servico, double valorRecebido) {
    final valorEsperado = servico.valorEsperado;
    
    StatusServico novoStatus;
    if (valorRecebido == valorEsperado) {
      novoStatus = StatusServico.pago;
    } else {
      novoStatus = StatusServico.divergente;
    }

    return Servico(
      id: servico.id,
      usuarioId: servico.usuarioId,
      data: servico.data,
      tipo: servico.tipo,
      valorHora: servico.valorHora,
      quantidade: servico.quantidade,
      valorRecebidoReal: valorRecebido,
      status: novoStatus,
    );
  }
}
