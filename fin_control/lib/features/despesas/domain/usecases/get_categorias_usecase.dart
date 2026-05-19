import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/categoria_despesa_repository.dart';

class GetCategoriasUseCase {
  final CategoriaDespesaRepository _repository;

  const GetCategoriasUseCase(this._repository);

  Future<List<CategoriaDespesa>> call(String usuarioId) {
    return _repository.getCategorias(usuarioId);
  }
}
