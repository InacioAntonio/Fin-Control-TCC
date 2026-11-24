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

  /// Grava vários plantões numa única requisição. Cada um já vem com o `id`
  /// gerado no app (importação, RF-06).
  Future<void> registrarEmLote(List<Servico> servicos);

  /// Exclui vários plantões numa única requisição (compensação, RN-08).
  Future<void> excluirVarios(List<String> ids);
}
