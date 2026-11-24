import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/listar_despesas_usecase.dart';

class ObterDespesasMensaisUseCase {
  final ListarDespesasUseCase _listarDespesas;

  const ObterDespesasMensaisUseCase(this._listarDespesas);

  Future<List<Despesa>> call(
    String usuarioId, {
    DateTime? mesReferencia,
  }) async {
    final todasDespesas = await _listarDespesas(usuarioId);
    final mes = mesReferencia ?? DateTime.now();
    final inicioMes = DateTime(mes.year, mes.month, 1);
    final fimMes = DateTime(mes.year, mes.month + 1, 0, 23, 59, 59);

    return todasDespesas.where((despesa) {
      return despesa.data.isAfter(
            inicioMes.subtract(const Duration(seconds: 1)),
          ) &&
          despesa.data.isBefore(fimMes.add(const Duration(seconds: 1)));
    }).toList();
  }
}
