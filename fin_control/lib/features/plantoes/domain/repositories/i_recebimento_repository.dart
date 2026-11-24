import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';

abstract class IRecebimentoRepository {
  /// Lançamentos de um plantão, do mais recente para o mais antigo.
  Future<List<Recebimento>> listarPorServico(String servicoId);

  /// Lançamentos do usuário cuja competência é o mês de [mes] (RN-06).
  Future<List<Recebimento>> listarPorCompetencia(
    String usuarioId,
    DateTime mes,
  );

  Future<void> criar(Recebimento recebimento);

  /// Cria vários lançamentos numa única requisição (importação, RF-06).
  Future<void> criarEmLote(List<Recebimento> recebimentos);
  Future<void> atualizar(Recebimento recebimento);
  Future<void> excluir(String recebimentoId);
}
