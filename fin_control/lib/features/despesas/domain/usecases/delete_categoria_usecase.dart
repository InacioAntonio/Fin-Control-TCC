import 'package:fin_control/features/despesas/domain/repositories/categoria_despesa_repository.dart';

class DeleteCategoriaUseCase {
  final CategoriaDespesaRepository _repository;

  const DeleteCategoriaUseCase(this._repository);

  Future<void> call(String id) {
    return _repository.deleteCategoria(id);
  }
}
