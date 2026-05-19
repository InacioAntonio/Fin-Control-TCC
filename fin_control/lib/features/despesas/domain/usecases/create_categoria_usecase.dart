import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/categoria_despesa_repository.dart';

class CreateCategoriaUseCase {
  final CategoriaDespesaRepository _repository;

  const CreateCategoriaUseCase(this._repository);

  Future<CategoriaDespesa> call(CategoriaDespesa categoria) {
    return _repository.createCategoria(categoria);
  }
}
