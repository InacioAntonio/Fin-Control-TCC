import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';

class BuscarDashboardUseCase {
  final IFinanceiroDashboardRepository _repository;

  const BuscarDashboardUseCase(this._repository);

  Future<DashboardData> call(String usuarioId, int mes, int ano) {
    return _repository.buscarDashboard(usuarioId, mes, ano);
  }
}
