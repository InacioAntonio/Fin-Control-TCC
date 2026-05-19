import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';

class CriarDespesaUseCase {
  final IDespesaRepository _repository;

  const CriarDespesaUseCase(this._repository);

  Future<void> call(Despesa despesa) async {
    await _repository.registrar(despesa);
  }
}
