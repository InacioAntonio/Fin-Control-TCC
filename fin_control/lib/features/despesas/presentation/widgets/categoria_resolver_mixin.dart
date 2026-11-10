import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/services/classificador_despesa_service.dart';

mixin CategoriaResolverMixin {
  final _classificador = ClassificadorDespesaService();

  String? resolverCategoriaId(
    List<CategoriaDespesa> categorias,
    String descricao,
  ) {
    final sugestao = _classificador.classificar(descricao);
    if (sugestao.isEmpty) return null;
    final encontrada = categorias.where(
      (c) => c.nome.toLowerCase() == sugestao.toLowerCase(),
    );
    if (encontrada.isNotEmpty) return encontrada.first.id;
    return categorias
            .where((c) => c.nome.toLowerCase() == 'outros')
            .firstOrNull
            ?.id ??
        (categorias.isNotEmpty ? categorias.first.id : null);
  }
}
