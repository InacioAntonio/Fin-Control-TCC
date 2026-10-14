import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class RegistrarPlantaoUseCase {
  final IServicoRepository _repository;

  const RegistrarPlantaoUseCase(this._repository);

  Future<void> call({
    required TipoServico tipoServico,
    required DateTime data,
    required double quantidade,
    required double valorHora,
    TipoPlantao? tipoPlantao,
    OrigemPlantao? origemPlantao,
    int percentualDesconto = 0,
    String? observacoes,
  }) async {
    final servico = Servico(
      id: '',
      usuarioId: tipoServico.usuarioId,
      tipo: tipoServico,
      data: data,
      valorHora: valorHora,
      quantidade: quantidade,
      percentualDesconto: percentualDesconto,
      valorRecebidoReal: 0,
      glosa: 0,
      status: StatusServico.pendente,
      tipoPlantao: tipoPlantao,
      origemPlantao: origemPlantao,
      observacoes: observacoes,
    );
    await _repository.registrar(servico);
  }
}
