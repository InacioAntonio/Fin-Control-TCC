import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';

const _sliceColors = [
  0xFF4C6EF5,
  0xFFFF6B6B,
  0xFF51CF66,
  0xFFFF922B,
  0xFFA855F7,
  0xFF20C997,
  0xFFE64980,
  0xFF74C0FC,
  0xFFFFD43B,
  0xFF868E96,
];

class FinanceiroDashboardDatasource {
  final SupabaseClient _client;

  const FinanceiroDashboardDatasource(this._client);

  Future<DashboardData> buscarDashboard(
    String usuarioId,
    int mes,
    int ano,
  ) async {
    final results = await Future.wait([
      _buscarReceitas(usuarioId, mes, ano),
      _buscarDespesas(usuarioId, mes, ano),
      _buscarMetas(usuarioId, mes, ano),
    ]);

    final receitasRows = results[0];
    final despesasRows = results[1];
    final metasRows = results[2];

    final totalReceitas = receitasRows.fold<double>(
      0,
      (sum, r) => sum + ((r['valor_recebido_real'] as num?)?.toDouble() ?? 0.0),
    );

    final receitasPorHospital = _agrupar(
      receitasRows,
      nomeKey: (r) => r['tipo_servico']?['nome'] as String? ?? 'Outro',
      valorKey: (r) => (r['valor_recebido_real'] as num?)?.toDouble() ?? 0.0,
    );

    final totalDespesas = despesasRows.fold<double>(
      0,
      (sum, r) => sum + ((r['valor'] as num?)?.toDouble() ?? 0.0),
    );

    final despesasPorCategoria = _agrupar(
      despesasRows,
      nomeKey: (r) => r['categoria']?['nome'] as String? ?? 'Outro',
      valorKey: (r) => (r['valor'] as num?)?.toDouble() ?? 0.0,
    );

    final metas = metasRows.map((row) => _toMeta(row, usuarioId)).toList();

    return DashboardData(
      totalReceitas: totalReceitas,
      totalDespesas: totalDespesas,
      despesasPorCategoria: despesasPorCategoria,
      receitasPorHospital: receitasPorHospital,
      metas: metas,
    );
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

  Future<List<Map<String, dynamic>>> _buscarReceitas(
    String usuarioId,
    int mes,
    int ano,
  ) async {
    final inicio = DateTime(ano, mes, 1).toIso8601String();
    final fim = DateTime(ano, mes + 1, 0, 23, 59, 59).toIso8601String();
    final rows = await _client
        .from('servico')
        .select('valor_recebido_real, tipo_servico:tipo_servico_id(nome)')
        .eq('usuario_id', usuarioId)
        .eq('status', 'PAGO')
        .gte('data', inicio)
        .lte('data', fim);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  Future<List<Map<String, dynamic>>> _buscarDespesas(
    String usuarioId,
    int mes,
    int ano,
  ) async {
    final inicio = DateTime(ano, mes, 1).toIso8601String();
    final fim = DateTime(ano, mes + 1, 0, 23, 59, 59).toIso8601String();
    final rows = await _client
        .from('despesa')
        .select('valor, categoria:categoria_id(nome)')
        .eq('usuario_id', usuarioId)
        .gte('data', inicio)
        .lte('data', fim);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  Future<List<Map<String, dynamic>>> _buscarMetas(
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
    return List<Map<String, dynamic>>.from(rows as List);
  }

  List<CategoriaValor> _agrupar(
    List<Map<String, dynamic>> rows, {
    required String Function(Map<String, dynamic>) nomeKey,
    required double Function(Map<String, dynamic>) valorKey,
  }) {
    final map = <String, double>{};
    for (final r in rows) {
      final nome = nomeKey(r);
      map[nome] = (map[nome] ?? 0) + valorKey(r);
    }
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.indexed
        .map(
          (e) => CategoriaValor(
            nome: e.$2.key,
            valor: e.$2.value,
            corHex: _sliceColors[e.$1 % _sliceColors.length],
          ),
        )
        .toList();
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
