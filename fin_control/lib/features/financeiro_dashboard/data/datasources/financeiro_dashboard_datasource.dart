import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';

/// Acesso às metas de economia. Receitas e despesas do dashboard não são
/// consultadas aqui: vêm do `ResultadoMensal` (ADR-0005).
class FinanceiroDashboardDatasource {
  final SupabaseClient _client;

  const FinanceiroDashboardDatasource(this._client);

  Future<List<MetaEconomia>> buscarMetas(
    String usuarioId,
    int mes,
    int ano,
  ) async {
    final rows = await _client
        .from('meta_economia')
        .select()
        .eq('usuario_id', usuarioId)
        .eq('mes', mes)
        .eq('ano', ano)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(
      rows as List,
    ).map((row) => _toMeta(row, usuarioId)).toList();
  }

  Future<void> criarMeta({
    required String usuarioId,
    required int mes,
    required int ano,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) async {
    await _client.from('meta_economia').insert({
      'usuario_id': usuarioId,
      'mes': mes,
      'ano': ano,
      'valor_meta': valorMeta,
      'percentual_alerta': percentualAlerta,
      'nome': nome,
    });
  }

  Future<void> atualizarMeta({
    required String id,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) async {
    await _client
        .from('meta_economia')
        .update({
          'valor_meta': valorMeta,
          'percentual_alerta': percentualAlerta,
          'nome': nome,
        })
        .eq('id', id);
  }

  Future<void> excluirMeta(String id) async {
    await _client.from('meta_economia').delete().eq('id', id);
  }

  MetaEconomia _toMeta(Map<String, dynamic> row, String usuarioId) {
    return MetaEconomia(
      id: row['id'] as String,
      usuarioId: usuarioId,
      mes: row['mes'] as int,
      ano: row['ano'] as int,
      valorMeta: (row['valor_meta'] as num).toDouble(),
      percentualAlerta: row['percentual_alerta'] as int,
      nome: (row['nome'] as String?) ?? 'Minha Meta',
    );
  }
}
