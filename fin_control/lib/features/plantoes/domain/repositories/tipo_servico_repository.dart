import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

abstract class TipoServicoRepository {
  Future<List<TipoServico>> getTiposServico(String usuarioId);
  Future<TipoServico> createTipoServico(TipoServico tipoServico);
  Future<TipoServico> updateTipoServico(TipoServico tipoServico);
  Future<void> deleteTipoServico(String id);

  /// Cria vários serviços numa única requisição, com o `id` gerado no app.
  Future<void> criarEmLote(List<TipoServico> tipos);

  /// Exclui vários serviços numa única requisição (compensação, RN-08).
  Future<void> excluirVarios(List<String> ids);
}
