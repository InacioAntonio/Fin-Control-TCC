import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

abstract class IServicoRepository {
  Future<List<Servico>> buscarPorUsuario(String usuarioId);
  Future<List<Servico>> buscarUltimos(String usuarioId, {int limite = 5});
  Future<List<Servico>> buscarPendentes(String usuarioId);
  Future<List<Servico>> buscarPendentesPorTipo(
    String usuarioId,
    String tipoServicoId,
  );
  Future<List<Servico>> buscarDivergencias(String usuarioId);

  /// Plantões do mesmo usuário, no mesmo local e no mesmo dia, exceto
  /// cancelados. Base do aviso de plantão parecido (RN-01 da spec).
  Future<List<Servico>> buscarSemelhantes({
    required String usuarioId,
    required String tipoServicoId,
    required DateTime data,
  });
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
    String? notaFiscal,
    DateTime? mesCompetencia,
  });
  Future<void> registrarContestacao({
    required String servicoId,
    required String motivo,
  });
}
