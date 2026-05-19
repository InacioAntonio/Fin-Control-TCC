import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';

class AtualizarDespesaUseCase {
  final IDespesaRepository _repository;

  const AtualizarDespesaUseCase(this._repository);

  Future<void> call(Despesa despesa) async {
    await _repository.atualizar(despesa);
  }
}
