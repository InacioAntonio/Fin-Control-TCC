import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/data/models/tipo_servico_model.dart';

class SupabaseTipoServicoRepository implements TipoServicoRepository {
  final SupabaseClient _client;

  SupabaseTipoServicoRepository(this._client);

  @override
  Future<List<TipoServico>> getTiposServico(String usuarioId) async {
    final response = await _client
        .from('tipo_servico')
        .select()
        .eq('usuario_id', usuarioId)
        .order('created_at', ascending: false);

    return response
        .map((json) => TipoServicoModel.fromJson(json).toEntity())
        .toList();
  }

  @override
  Future<TipoServico> createTipoServico(TipoServico tipoServico) async {
    final response = await _client
        .from('tipo_servico')
        .insert(TipoServicoModel.fromEntity(tipoServico).toJson()..remove('id'))
        .select()
        .single();

    return TipoServicoModel.fromJson(response).toEntity();
  }

  @override
  Future<TipoServico> updateTipoServico(TipoServico tipoServico) async {
    final response = await _client
        .from('tipo_servico')
        .update(TipoServicoModel.fromEntity(tipoServico).toJson())
        .eq('id', tipoServico.id)
        .select()
        .single();

    return TipoServicoModel.fromJson(response).toEntity();
  }

  @override
  Future<void> deleteTipoServico(String id) async {
    await _client.from('tipo_servico').delete().eq('id', id);
  }

  @override
  Future<void> criarEmLote(List<TipoServico> tipos) async {
    if (tipos.isEmpty) return;
    await _client.from('tipo_servico').insert([
      for (final t in tipos) TipoServicoModel.fromEntity(t).toJson(),
    ]);
  }

  @override
  Future<void> excluirVarios(List<String> ids) async {
    if (ids.isEmpty) return;
    await _client.from('tipo_servico').delete().inFilter('id', ids);
  }
}
