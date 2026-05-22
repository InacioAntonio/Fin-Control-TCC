import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class BuscarPendentesUseCase {
  final IServicoRepository _repository;

  const BuscarPendentesUseCase(this._repository);

  Future<List<Servico>> call(String usuarioId) async {
    final servicos = await _repository.buscarPorUsuario(usuarioId);
    return servicos
        .where((s) => s.status == StatusServico.pendente)
        .toList();
  }
}
