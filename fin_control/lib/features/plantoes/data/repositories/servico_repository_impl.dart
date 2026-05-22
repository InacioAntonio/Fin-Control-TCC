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
  Future<void> registrar(Servico servico) async {
    final model = _criarModelo(servico);
    await _client.from('servico').insert(model.toJson());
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
          'status': novo.name.toUpperCase(),
          'valor_recebido_real': valor,
        })
        .eq('id', id);
  }

  List<Servico> _converter(List<dynamic> data) {
    return data.map((json) => ServicoModel.fromJson(json)).toList();
  }

  ServicoModel _criarModelo(Servico servico) {
    return ServicoModel(
      id: servico.id,
      usuarioId: servico.usuarioId,
      tipo: servico.tipo,
      data: servico.data,
      valorHora: servico.valorHora,
      quantidade: servico.quantidade,
      valorRecebidoReal: servico.valorRecebidoReal,
      status: servico.status,
    );
  }
}
