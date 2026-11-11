import 'package:fin_control/features/plantoes/domain/entities/resultado_registro_plantao.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class RegistrarPlantaoUseCase {
  final IServicoRepository _repository;

  const RegistrarPlantaoUseCase(this._repository);

  /// Com [confirmarSemelhante] `false`, não grava se já houver plantão no mesmo
  /// local e dia (RN-01): devolve [PlantaoSemelhanteEncontrado] para o usuário
  /// decidir. Com `true`, grava direto (RN-04: o aviso nunca bloqueia).
  Future<ResultadoRegistroPlantao> call({
    required TipoServico tipoServico,
    required DateTime data,
    required double quantidade,
    required double valorHora,
    TipoPlantao? tipoPlantao,
    OrigemPlantao? origemPlantao,
    int percentualDesconto = 0,
    String? observacoes,
    bool confirmarSemelhante = false,
  }) async {
    if (!confirmarSemelhante) {
      final semelhantes = await _repository.buscarSemelhantes(
        usuarioId: tipoServico.usuarioId,
        tipoServicoId: tipoServico.id,
        data: data,
      );
      if (semelhantes.isNotEmpty) {
        return PlantaoSemelhanteEncontrado(semelhantes);
      }
    }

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
    return const PlantaoRegistrado();
  }
}
