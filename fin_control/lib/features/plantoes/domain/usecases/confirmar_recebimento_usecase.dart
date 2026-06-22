import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';

class ConfirmarRecebimentoUseCase {
  final IServicoRepository _repository;
  final CalcularStatusRecebimentoUseCase _calcularStatus;

  const ConfirmarRecebimentoUseCase(this._repository, this._calcularStatus);

  Future<StatusServico> call({
    required Servico servico,
    required double valorRecebido,
    required double glosa,
    String? observacoes,
    String? notaFiscal,
    DateTime? mesCompetencia,
  }) async {
    final resultado = _calcularStatus(
      servico: servico,
      valorRecebido: valorRecebido,
      glosa: glosa,
    );

    await _repository.atualizarRecebimento(
      servicoId: servico.id,
      valorRecebidoReal: valorRecebido,
      glosa: glosa,
      novoStatus: resultado.status,
      observacoes: observacoes,
      notaFiscal: notaFiscal,
      mesCompetencia: mesCompetencia,
    );

    return resultado.status;
  }
}
