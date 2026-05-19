import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';

class UpdateTipoServicoUseCase {
  final TipoServicoRepository _repository;

  const UpdateTipoServicoUseCase(this._repository);

  Future<TipoServico> call(TipoServico tipoServico) {
    return _repository.updateTipoServico(tipoServico);
  }
}
