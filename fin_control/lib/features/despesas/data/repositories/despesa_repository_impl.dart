import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';
import 'package:fin_control/features/despesas/data/models/despesa_model.dart';

class DespesaRepositoryImpl implements IDespesaRepository {
  final SupabaseClient _client;

  const DespesaRepositoryImpl(this._client);

  @override
  Future<List<Despesa>> buscarPorUsuario(String usuarioId) async {
    final response = await _client
        .from('despesa')
        .select('*, categoria:categoria_despesa(*)')
        .eq('usuario_id', usuarioId)
        .order('data', ascending: false);

    return _converter(response);
  }

  @override
  Future<void> registrar(Despesa despesa) async {
    await _client.from('despesa').insert({
      'usuario_id': despesa.usuarioId,
      'categoria_id': despesa.categoria.id,
      'descricao': despesa.descricao,
      'valor': despesa.valor,
      'data': despesa.data.toIso8601String(),
    });
  }

  @override
  Future<void> atualizar(Despesa despesa) async {
    await _client
        .from('despesa')
        .update({
          'usuario_id': despesa.usuarioId,
          'categoria_id': despesa.categoria.id,
          'descricao': despesa.descricao,
          'valor': despesa.valor,
          'data': despesa.data.toIso8601String(),
        })
        .eq('id', despesa.id);
  }

  @override
  Future<void> deletar(String id) async {
    await _client.from('despesa').delete().eq('id', id);
  }

  List<Despesa> _converter(List<dynamic> data) {
    final list = data
        .map((json) => DespesaModel.fromJson(json as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => b.data.compareTo(a.data));
    return list;
  }
}
