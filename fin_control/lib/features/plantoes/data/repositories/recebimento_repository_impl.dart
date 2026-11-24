import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/plantoes/data/models/recebimento_model.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';

class RecebimentoRepositoryImpl implements IRecebimentoRepository {
  final SupabaseClient _client;

  const RecebimentoRepositoryImpl(this._client);

  @override
  Future<List<Recebimento>> listarPorServico(String servicoId) async {
    final response = await _client
        .from('recebimento')
        .select()
        .eq('servico_id', servicoId)
        .order('data_pagamento', ascending: false, nullsFirst: false)
        .order('created_at', ascending: false);
    return response.map(RecebimentoModel.fromJson).toList();
  }

  @override
  Future<List<Recebimento>> listarPorCompetencia(
    String usuarioId,
    DateTime mes,
  ) async {
    final competencia =
        '${mes.year.toString().padLeft(4, '0')}-'
        '${mes.month.toString().padLeft(2, '0')}-01';
    final response = await _client
        .from('recebimento')
        .select('*, servico:servico(tipo:tipo_servico(nome))')
        .eq('usuario_id', usuarioId)
        .eq('competencia', competencia);
    return response.map(RecebimentoModel.fromJson).toList();
  }

  @override
  Future<void> criar(Recebimento recebimento) async {
    await _client
        .from('recebimento')
        .insert(RecebimentoModel.toJson(recebimento));
  }

  @override
  Future<void> criarEmLote(List<Recebimento> recebimentos) async {
    if (recebimentos.isEmpty) return;
    await _client.from('recebimento').insert([
      for (final r in recebimentos) RecebimentoModel.toJson(r),
    ]);
  }

  @override
  Future<void> atualizar(Recebimento recebimento) async {
    await _client
        .from('recebimento')
        .update({
          ...RecebimentoModel.toJson(recebimento),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', recebimento.id);
  }

  @override
  Future<void> excluir(String recebimentoId) async {
    await _client.from('recebimento').delete().eq('id', recebimentoId);
  }
}
