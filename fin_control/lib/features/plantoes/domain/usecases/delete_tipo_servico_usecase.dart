import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';

class DeleteTipoServicoUseCase {
  final TipoServicoRepository _repository;

  const DeleteTipoServicoUseCase(this._repository);

  Future<void> call(String id) {
    return _repository.deleteTipoServico(id);
  }
}
