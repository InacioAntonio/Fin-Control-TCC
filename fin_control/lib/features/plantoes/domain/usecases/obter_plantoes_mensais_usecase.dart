import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';

/// Plantões do mês, pela regra única de mês: competência quando informada, senão
/// a data do plantão (`Servico.pertenceAoMes`). Um plantão pertence a um só mês.
class ObterPlantoesMensaisUseCase {
  final BuscarServicosUseCase _buscarServicos;

  const ObterPlantoesMensaisUseCase(this._buscarServicos);

  Future<List<Servico>> call(
    String usuarioId, {
    DateTime? mesReferencia,
  }) async {
    final todosServicos = await _buscarServicos(usuarioId);
    final mes = mesReferencia ?? DateTime.now();

    return todosServicos
        .where((servico) => servico.pertenceAoMes(mes))
        .toList();
  }
}
