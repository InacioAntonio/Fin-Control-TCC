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
    final usuarioId = despesa.usuarioId.trim().isNotEmpty
        ? despesa.usuarioId
        : (_client.auth.currentUser?.id ?? '');
    if (usuarioId.isEmpty) {
      throw Exception('ID do usuário não fornecido para registrar despesa.');
    }

    await _client.from('despesa').insert({
      'usuario_id': usuarioId,
      'categoria_id': despesa.categoria.id,
      'descricao': despesa.descricao,
      'valor': despesa.valor,
      'data': despesa.data.toIso8601String(),
    });
  }

  @override
  Future<void> atualizar(Despesa despesa) async {
    final payload = <String, dynamic>{
      'categoria_id': despesa.categoria.id,
      'descricao': despesa.descricao,
      'valor': despesa.valor,
      'data': despesa.data.toIso8601String(),
    };

    final usuarioId = despesa.usuarioId.trim().isNotEmpty
        ? despesa.usuarioId
        : _client.auth.currentUser?.id;
    if (usuarioId != null && usuarioId.isNotEmpty) {
      payload['usuario_id'] = usuarioId;
    }

    await _client
        .from('despesa')
        .update(payload)
        .eq('id', despesa.id);
  }

  @override
  Future<void> deletar(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      throw Exception('ID inválido para deletar despesa.');
    }
    await _client.from('despesa').delete().eq('id', cleanId);
  }

  List<Despesa> _converter(List<dynamic> data) {
    final list = data
        .map((json) => DespesaModel.fromJson(json as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => b.data.compareTo(a.data));
    return list;
  }
}
