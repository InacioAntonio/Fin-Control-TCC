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
  Future<void> atualizarStatus(
    String id,
    StatusServico novo,
    double valor,
  ) async {
    await _client
        .from('servico')
        .update({
          'status': ServicoModel.statusToDb(novo),
          'valor_recebido_real': valor,
        })
        .eq('id', id);
  }

  @override
  Future<void> atualizarRecebimento({
    required String servicoId,
    required double valorRecebidoReal,
    required double glosa,
    required StatusServico novoStatus,
    String? observacoes,
    String? notaFiscal,
    DateTime? mesCompetencia,
  }) async {
    final data = <String, dynamic>{
      'valor_recebido_real': valorRecebidoReal,
      'glosa': glosa,
      'status': ServicoModel.statusToDb(novoStatus),
    };
    if (observacoes != null) data['observacoes'] = observacoes;
    if (notaFiscal != null) data['nota_fiscal'] = notaFiscal;
    if (mesCompetencia != null) {
      data['mes_competencia'] = mesCompetencia.toIso8601String();
    }
    await _client.from('servico').update(data).eq('id', servicoId);
  }

  @override
  Future<void> registrarContestacao({
    required String servicoId,
    required String motivo,
  }) async {
    await _client
        .from('servico')
        .update({
          'motivo_contestacao': motivo,
          'contestado_em': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', servicoId);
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
