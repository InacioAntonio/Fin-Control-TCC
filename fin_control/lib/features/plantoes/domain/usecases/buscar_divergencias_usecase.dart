import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class BuscarDivergenciasUseCase {
  final IServicoRepository _repository;

  const BuscarDivergenciasUseCase(this._repository);

  Future<List<Servico>> call(String usuarioId) {
    return _repository.buscarDivergencias(usuarioId);
  }
}
