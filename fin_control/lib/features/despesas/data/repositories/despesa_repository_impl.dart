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
        .from('despesas')
        .select('*, categoria:categorias_despesa(*)')
        .eq('usuario_id', usuarioId);

    return _converter(response);
  }

  @override
  Future<void> registrar(Despesa despesa) async {
    final model = _criarModelo(despesa);
    await _client.from('despesas').insert(model.toJson());
  }

  List<Despesa> _converter(List<dynamic> data) {
    return data.map((json) => DespesaModel.fromJson(json)).toList();
  }

  DespesaModel _criarModelo(Despesa despesa) {
    return DespesaModel(
      id: despesa.id,
      usuarioId: despesa.usuarioId,
      categoria: despesa.categoria,
      descricao: despesa.descricao,
      valor: despesa.valor,
      data: despesa.data,
    );
  }
}
