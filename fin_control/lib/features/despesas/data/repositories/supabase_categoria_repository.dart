import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/categoria_despesa_repository.dart';
import 'package:fin_control/features/despesas/data/models/categoria_despesa_model.dart'; // usado no fromJson

class SupabaseCategoriaRepository implements CategoriaDespesaRepository {
  final SupabaseClient _client;

  SupabaseCategoriaRepository(this._client);

  @override
  Future<List<CategoriaDespesa>> getCategorias(String usuarioId) async {
    final response = await _client
        .from('categoria_despesa')
        .select()
        .or('usuario_id.eq.$usuarioId,usuario_id.is.null')
        .order('is_sistema', ascending: true)
        .order('nome', ascending: true);

    return response
        .map((json) => CategoriaDespesaModel.fromJson(json))
        .toList();
  }

  @override
  Future<CategoriaDespesa> createCategoria(CategoriaDespesa categoria) async {
    final response = await _client
        .from('categoria_despesa')
        .insert({'usuario_id': categoria.usuarioId, 'nome': categoria.nome})
        .select()
        .single();

    return CategoriaDespesaModel.fromJson(response);
  }

  @override
  Future<CategoriaDespesa> updateCategoria(CategoriaDespesa categoria) async {
    final response = await _client
        .from('categoria_despesa')
        .update({'usuario_id': categoria.usuarioId, 'nome': categoria.nome})
        .eq('id', categoria.id)
        .select()
        .single();

    return CategoriaDespesaModel.fromJson(response);
  }

  @override
  Future<void> deleteCategoria(String id) async {
    await _client.from('categoria_despesa').delete().eq('id', id);
  }
}
