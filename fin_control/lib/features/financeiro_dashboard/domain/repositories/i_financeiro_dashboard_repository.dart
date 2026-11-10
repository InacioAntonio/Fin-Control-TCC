import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';

abstract interface class IFinanceiroDashboardRepository {
  Future<DashboardData> buscarDashboard(String usuarioId, int mes, int ano);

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
