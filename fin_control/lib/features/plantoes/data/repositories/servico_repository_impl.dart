import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/data/models/servico_model.dart';

class ServicoRepositoryImpl implements IServicoRepository {
  final SupabaseClient _client;

  const ServicoRepositoryImpl(this._client);

  @override
  Future<List<Servico>> buscarPorUsuario(String usuarioId) async {
    final response = await _client
        .from('servico')
        .select('*, tipo:tipo_servico(*)')
        .eq('usuario_id', usuarioId);

    return _converter(response);
  }

  @override
  Future<List<Servico>> buscarUltimos(
    String usuarioId, {
    int limite = 5,
  }) async {
    final response = await _client
        .from('servico')
        .select('*, tipo:tipo_servico(*)')
        .eq('usuario_id', usuarioId)
        .order('data', ascending: false)
        .limit(limite);

    return _converter(response);
  }

  @override
  Future<List<Servico>> buscarPendentes(String usuarioId) async {
    final response = await _client
        .from('servico')
        .select('*, tipo:tipo_servico(*)')
        .eq('usuario_id', usuarioId);

    return _converter(response);
  }

  @override
  Future<List<Servico>> buscarPendentesPorTipo(
    String usuarioId,
    String tipoServicoId,
  ) async {
    final response = await _client
        .from('servico')
        .select('*, tipo:tipo_servico(*)')
        .eq('usuario_id', usuarioId)
        .eq('tipo_servico_id', tipoServicoId);

    return _converter(response);
  }

  @override
  Future<List<Servico>> buscarDivergencias(String usuarioId) async {
    final response = await _client
        .from('servico')
        .select('*, tipo:tipo_servico(*)')
        .eq('usuario_id', usuarioId)
        .or('status.eq.DIVERGENTE,status.eq.PAGO_PARCIAL')
        .order('data', ascending: false);

    return _converter(response);
  }

  @override
  Future<List<Servico>> buscarSemelhantes({
    required String usuarioId,
    required String tipoServicoId,
    required DateTime data,
  }) async {
    final dia = data.toIso8601String().substring(0, 10);
    final response = await _client
        .from('servico')
        .select('*, tipo:tipo_servico(*)')
        .eq('usuario_id', usuarioId)
        .eq('tipo_servico_id', tipoServicoId)
        .eq('data', dia)
        .neq('status', ServicoModel.statusToDb(StatusServico.cancelado));

    return _converter(response);
  }

  @override
  Future<void> registrar(Servico servico) async {
    final model = _criarModelo(servico);
    final data = model.toJson();
    try {
      await _client.from('servico').insert(data);
    } on PostgrestException catch (e) {
      if (e.message.contains('origem_plantao') &&
          data.containsKey('origem_plantao')) {
        final fallback = Map<String, dynamic>.from(data)
          ..remove('origem_plantao');
        await _client.from('servico').insert(fallback);
      } else {
        rethrow;
      }
    }
  }

  @override
  Future<void> registrarEmLote(List<Servico> servicos) async {
    if (servicos.isEmpty) return;
    await _client.from('servico').insert([
      for (final s in servicos) _criarModelo(s).toJson(),
    ]);
  }

  @override
  Future<void> excluirVarios(List<String> ids) async {
    if (ids.isEmpty) return;
    await _client.from('servico').delete().inFilter('id', ids);
  }

  List<Servico> _converter(List<dynamic> data) {
    return data
        .map((json) => ServicoModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  ServicoModel _criarModelo(Servico servico) {
    return ServicoModel(
      id: servico.id,
      usuarioId: servico.usuarioId,
      tipo: servico.tipo,
      data: servico.data,
      valorHora: servico.valorHora,
      quantidade: servico.quantidade,
      percentualDesconto: servico.percentualDesconto,
      valorRecebidoReal: servico.valorRecebidoReal,
      glosa: servico.glosa,
      status: servico.status,
      tipoPlantao: servico.tipoPlantao,
      origemPlantao: servico.origemPlantao,
      observacoes: servico.observacoes,
      notaFiscal: servico.notaFiscal,
      mesCompetencia: servico.mesCompetencia,
      statusRelatorio: servico.statusRelatorio,
    );
  }
}
