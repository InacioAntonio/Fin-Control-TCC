import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';

class SalvarMetaUseCase {
  final IFinanceiroDashboardRepository _repository;

  const SalvarMetaUseCase(this._repository);

  Future<void> call({
    required String usuarioId,
    required int mes,
    required int ano,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) {
    return _repository.salvarMeta(
      usuarioId: usuarioId,
      mes: mes,
      ano: ano,
      valorMeta: valorMeta,
      percentualAlerta: percentualAlerta,
      nome: nome,
    );
  }
}
