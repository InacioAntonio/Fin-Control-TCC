import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class RegistrarRecebimentoUseCase {
  static const double _margemAceitavel = 0.01;

  Servico call(Servico servico, double valorRecebido) {
    final diferenca = (valorRecebido - servico.valorEsperado).abs();

    final novoStatus = diferenca <= _margemAceitavel
        ? StatusServico.pago
        : StatusServico.divergente;

    return Servico(
      id: servico.id,
      usuarioId: servico.usuarioId,
      data: servico.data,
      tipo: servico.tipo,
      valorHora: servico.valorHora,
      quantidade: servico.quantidade,
      percentualDesconto: servico.percentualDesconto,
      valorRecebidoReal: valorRecebido,
      glosa: servico.glosa,
      status: novoStatus,
      tipoPlantao: servico.tipoPlantao,
      observacoes: servico.observacoes,
    );
  }
}
