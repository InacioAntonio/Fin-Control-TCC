import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';

class ListarDespesasUseCase {
  final IDespesaRepository _repository;

  const ListarDespesasUseCase(this._repository);

  Future<List<Despesa>> call(String usuarioId) async {
    return await _repository.buscarPorUsuario(usuarioId);
  }
}
