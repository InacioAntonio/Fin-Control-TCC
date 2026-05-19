import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';

class CreateTipoServicoUseCase {
  final TipoServicoRepository _repository;

  const CreateTipoServicoUseCase(this._repository);

  Future<TipoServico> call(TipoServico tipoServico) {
    return _repository.createTipoServico(tipoServico);
  }
}
