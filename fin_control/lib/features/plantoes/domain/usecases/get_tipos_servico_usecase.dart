import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';

class GetTiposServicoUseCase {
  final TipoServicoRepository _repository;

  const GetTiposServicoUseCase(this._repository);

  Future<List<TipoServico>> call(String usuarioId) {
    return _repository.getTiposServico(usuarioId);
  }
}
