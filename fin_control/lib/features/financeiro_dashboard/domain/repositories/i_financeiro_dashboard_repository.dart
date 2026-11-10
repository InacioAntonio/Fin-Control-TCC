import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';

abstract interface class IFinanceiroDashboardRepository {
  /// Metas do mês, na ordem de criação. Receitas e despesas não passam por
  /// aqui: vêm do `ResultadoMensal` (ADR-0005).
  Future<List<MetaEconomia>> buscarMetas(String usuarioId, int mes, int ano);

  Future<void> criarMeta({
    required String usuarioId,
    required int mes,
    required int ano,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  });

  Future<void> atualizarMeta({
    required String id,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  });

  Future<void> excluirMeta(String id);
}
