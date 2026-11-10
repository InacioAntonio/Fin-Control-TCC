import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';

class ObterPlantoesMensaisUseCase {
  final BuscarServicosUseCase _buscarServicos;

  const ObterPlantoesMensaisUseCase(this._buscarServicos);

  Future<List<Servico>> call(
    String usuarioId, {
    DateTime? mesReferencia,
  }) async {
    final todosServicos = await _buscarServicos(usuarioId);
    final mes = mesReferencia ?? DateTime.now();

    return todosServicos.where((servico) {
      final dataLocal = servico.data.toLocal();
      final dataMatch =
          (dataLocal.year == mes.year && dataLocal.month == mes.month) ||
          (servico.data.year == mes.year && servico.data.month == mes.month);

      final competenciaMatch =
          servico.mesCompetencia != null &&
          ((servico.mesCompetencia!.toLocal().year == mes.year &&
                  servico.mesCompetencia!.toLocal().month == mes.month) ||
              (servico.mesCompetencia!.year == mes.year &&
                  servico.mesCompetencia!.month == mes.month));

      return dataMatch || competenciaMatch;
    }).toList();
  }
}
