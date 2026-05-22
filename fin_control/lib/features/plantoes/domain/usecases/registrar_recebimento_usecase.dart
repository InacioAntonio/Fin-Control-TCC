import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';

class RegistrarRecebimentoUseCase {
  final CalcularStatusRecebimentoUseCase _calcularStatus;

  const RegistrarRecebimentoUseCase(this._calcularStatus);

  Servico call(Servico servico, double valorRecebido, {double glosa = 0}) {
    final resultado = _calcularStatus(
      servico: servico,
      valorRecebido: valorRecebido,
      glosa: glosa,
    );

    return Servico(
      id: servico.id,
      usuarioId: servico.usuarioId,
      data: servico.data,
      tipo: servico.tipo,
      valorHora: servico.valorHora,
      quantidade: servico.quantidade,
      percentualDesconto: servico.percentualDesconto,
      valorRecebidoReal: valorRecebido,
      glosa: glosa,
      status: resultado.status,
      tipoPlantao: servico.tipoPlantao,
      observacoes: servico.observacoes,
    );
  }
}
