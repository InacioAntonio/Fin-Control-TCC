import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class BuscarUltimosPlantoesUseCase {
  final IServicoRepository _repository;

  const BuscarUltimosPlantoesUseCase(this._repository);

  Future<List<Servico>> call(String usuarioId, {int limite = 5}) {
    return _repository.buscarUltimos(usuarioId, limite: limite);
  }
}
