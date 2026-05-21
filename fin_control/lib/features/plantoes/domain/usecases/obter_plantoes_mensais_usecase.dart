import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';

class ObterPlantoesMensaisUseCase {
  final BuscarServicosUseCase _buscarServicos;

  const ObterPlantoesMensaisUseCase(this._buscarServicos);

  Future<List<Servico>> call(String usuarioId, {DateTime? mesReferencia}) async {
    final todosServicos = await _buscarServicos(usuarioId);
    final mes = mesReferencia ?? DateTime.now();
    final inicioMes = DateTime(mes.year, mes.month, 1);
    final fimMes = DateTime(mes.year, mes.month + 1, 0, 23, 59, 59);

    return todosServicos.where((servico) {
      return servico.data.isAfter(inicioMes.subtract(const Duration(seconds: 1))) &&
          servico.data.isBefore(fimMes.add(const Duration(seconds: 1)));
    }).toList();
  }
}
