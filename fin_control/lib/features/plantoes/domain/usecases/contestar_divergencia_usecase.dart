import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class ContestarDivergenciaUseCase {
  final IServicoRepository _repository;

  const ContestarDivergenciaUseCase(this._repository);

  /// Persiste o motivo da contestação no próprio serviço.
  Future<void> call({required String servicoId, required String motivo}) {
    final texto = motivo.trim();
    if (texto.isEmpty) {
      throw ArgumentError('Descreva o motivo da contestação.');
    }
    return _repository.registrarContestacao(
      servicoId: servicoId,
      motivo: texto,
    );
  }
}
