import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

abstract class IServicoRepository {
  Future<List<Servico>> buscarPorUsuario(String usuarioId);
  Future<void> registrar(Servico servico);
  Future<void> atualizarStatus(String servicoId, StatusServico novoStatus, double valorRecebidoReal);
}
