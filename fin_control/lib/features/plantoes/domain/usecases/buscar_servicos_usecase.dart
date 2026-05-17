import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class BuscarServicosUseCase {
  final IServicoRepository _repository;

  const BuscarServicosUseCase(this._repository);

  Future<List<Servico>> call(String usuarioId) async {
    return _repository.buscarPorUsuario(usuarioId);
  }
}
