import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/categoria_despesa_repository.dart';

class InicializarCategoriasPadraoUseCase {
  final CategoriaDespesaRepository _repository;

  const InicializarCategoriasPadraoUseCase(this._repository);

  Future<List<CategoriaDespesa>> call(String usuarioId) async {
    final categoriasPadrao = [
      'Transporte',
      'Alimentação',
      'Saúde',
      'Lazer',
      'Moradia',
      'Outros',
    ];

    final criadas = <CategoriaDespesa>[];

    for (final nome in categoriasPadrao) {
      final categoria = CategoriaDespesa(
        id: '',
        usuarioId: usuarioId,
        nome: nome,
      );
      final criada = await _repository.createCategoria(categoria);
      criadas.add(criada);
    }

    return criadas;
  }
}
