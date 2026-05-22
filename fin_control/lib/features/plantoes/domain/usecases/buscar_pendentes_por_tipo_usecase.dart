import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class BuscarPendentesPorTipoUseCase {
  final IServicoRepository _repository;

  const BuscarPendentesPorTipoUseCase(this._repository);

  Future<List<Servico>> call(String usuarioId, String tipoServicoId) async {
    return _repository.buscarPendentesPorTipo(usuarioId, tipoServicoId);
  }
}
