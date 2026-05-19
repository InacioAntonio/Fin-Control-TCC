import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';

class DeletarDespesaUseCase {
  final IDespesaRepository _repository;

  const DeletarDespesaUseCase(this._repository);

  Future<void> call(String id) async {
    await _repository.deletar(id);
  }
}
