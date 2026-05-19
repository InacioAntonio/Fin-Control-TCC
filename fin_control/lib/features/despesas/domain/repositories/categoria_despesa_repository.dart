import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';

abstract class CategoriaDespesaRepository {
  Future<List<CategoriaDespesa>> getCategorias(String usuarioId);
  Future<CategoriaDespesa> createCategoria(CategoriaDespesa categoria);
  Future<CategoriaDespesa> updateCategoria(CategoriaDespesa categoria);
  Future<void> deleteCategoria(String id);
}
