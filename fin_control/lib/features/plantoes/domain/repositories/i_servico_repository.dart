import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

abstract class IServicoRepository {
  Future<List<Servico>> buscarPorUsuario(String usuarioId);
  Future<List<Servico>> buscarPendentes(String usuarioId);
  Future<List<Servico>> buscarPendentesPorTipo(
    String usuarioId,
    String tipoServicoId,
  );
  Future<void> registrar(Servico servico);
  Future<void> atualizarStatus(
    String servicoId,
    StatusServico novoStatus,
    double valorRecebidoReal,
  );
  Future<void> atualizarRecebimento({
    required String servicoId,
    required double valorRecebidoReal,
    required double glosa,
    required StatusServico novoStatus,
    String? observacoes,
  });
}
