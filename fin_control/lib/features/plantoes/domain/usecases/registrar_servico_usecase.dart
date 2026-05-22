import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class RegistrarServicoUseCase {
  final IServicoRepository _repository;

  const RegistrarServicoUseCase(this._repository);

  /// Cria um Servico (registro real) a partir de um TipoServico (template)
  /// com o valor efetivamente recebido e persiste no banco.
  Future<void> call({
    required TipoServico tipoServico,
    required double valorRecebido,
    required double quantidade,
    DateTime? data,
  }) async {
    final valorEsperado = tipoServico.valorServico * quantidade;

    final StatusServico status;
    if (valorRecebido == valorEsperado) {
      status = StatusServico.pago;
    } else if (valorRecebido > 0) {
      status = StatusServico.divergente;
    } else {
      status = StatusServico.pendente;
    }

    final servico = Servico(
      id: '',
      usuarioId: tipoServico.usuarioId,
      tipo: tipoServico,
      data: data ?? DateTime.now(),
      valorHora: tipoServico.valorServico,
      quantidade: quantidade,
      valorRecebidoReal: valorRecebido,
      status: status,
    );

    await _repository.registrar(servico);
  }
}
