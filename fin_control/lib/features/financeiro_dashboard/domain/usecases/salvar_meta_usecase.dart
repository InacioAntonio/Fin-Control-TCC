import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';

/// Cria uma meta nova (quando [id] é nulo) ou atualiza a meta existente.
///
/// Um mês pode ter várias metas; cada criação gera uma meta nova.
class SalvarMetaUseCase {
  final IFinanceiroDashboardRepository _repository;

  const SalvarMetaUseCase(this._repository);

  Future<void> call({
    String? id,
    required String usuarioId,
    required int mes,
    required int ano,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) {
    if (id != null) {
      return _repository.atualizarMeta(
        id: id,
        valorMeta: valorMeta,
        percentualAlerta: percentualAlerta,
        nome: nome,
      );
    }
    return _repository.criarMeta(
      usuarioId: usuarioId,
      mes: mes,
      ano: ano,
      valorMeta: valorMeta,
      percentualAlerta: percentualAlerta,
      nome: nome,
    );
  }
}
