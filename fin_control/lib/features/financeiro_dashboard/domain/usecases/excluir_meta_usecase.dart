import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';

class ExcluirMetaUseCase {
  final IFinanceiroDashboardRepository _repository;

  const ExcluirMetaUseCase(this._repository);

  Future<void> call(String id) => _repository.excluirMeta(id);
}
