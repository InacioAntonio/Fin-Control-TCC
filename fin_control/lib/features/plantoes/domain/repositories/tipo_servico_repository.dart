import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

abstract class TipoServicoRepository {
  Future<List<TipoServico>> getTiposServico(String usuarioId);
  Future<TipoServico> createTipoServico(TipoServico tipoServico);
  Future<TipoServico> updateTipoServico(TipoServico tipoServico);
  Future<void> deleteTipoServico(String id);
}
