import 'package:fin_control/features/financeiro_dashboard/data/datasources/financeiro_dashboard_datasource.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';

class FinanceiroDashboardRepositoryImpl
    implements IFinanceiroDashboardRepository {
  final FinanceiroDashboardDatasource _datasource;

  const FinanceiroDashboardRepositoryImpl(this._datasource);

  @override
  Future<DashboardData> buscarDashboard(
    String usuarioId,
    int mes,
    int ano,
  ) {
    return _datasource.buscarDashboard(usuarioId, mes, ano);
  }

  @override
  Future<void> salvarMeta({
    required String usuarioId,
    required int mes,
    required int ano,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) {
    return _datasource.salvarMeta(
      usuarioId: usuarioId,
      mes: mes,
      ano: ano,
      valorMeta: valorMeta,
      percentualAlerta: percentualAlerta,
      nome: nome,
    );
  }
}
