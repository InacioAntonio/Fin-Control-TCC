import 'package:fin_control/features/financeiro_dashboard/data/datasources/financeiro_dashboard_datasource.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';

class FinanceiroDashboardRepositoryImpl
    implements IFinanceiroDashboardRepository {
  final FinanceiroDashboardDatasource _datasource;

  const FinanceiroDashboardRepositoryImpl(this._datasource);

  @override
  Future<List<MetaEconomia>> buscarMetas(String usuarioId, int mes, int ano) {
    return _datasource.buscarMetas(usuarioId, mes, ano);
  }

  @override
  Future<void> criarMeta({
    required String usuarioId,
    required int mes,
    required int ano,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) {
    return _datasource.criarMeta(
      usuarioId: usuarioId,
      mes: mes,
      ano: ano,
      valorMeta: valorMeta,
      percentualAlerta: percentualAlerta,
      nome: nome,
    );
  }

  @override
  Future<void> atualizarMeta({
    required String id,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) {
    return _datasource.atualizarMeta(
      id: id,
      valorMeta: valorMeta,
      percentualAlerta: percentualAlerta,
      nome: nome,
    );
  }

  @override
  Future<void> excluirMeta(String id) => _datasource.excluirMeta(id);
}
