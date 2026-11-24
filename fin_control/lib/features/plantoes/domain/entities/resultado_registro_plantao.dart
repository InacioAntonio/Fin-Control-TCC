import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

/// Resultado de tentar cadastrar um plantão: gravou, ou achou plantões
/// parecidos e precisa da confirmação do usuário antes de gravar.
sealed class ResultadoRegistroPlantao {
  const ResultadoRegistroPlantao();
}

final class PlantaoRegistrado extends ResultadoRegistroPlantao {
  const PlantaoRegistrado();
}

final class PlantaoSemelhanteEncontrado extends ResultadoRegistroPlantao {
  /// Plantões já cadastrados no mesmo local e dia. Nada foi gravado.
  final List<Servico> semelhantes;

  const PlantaoSemelhanteEncontrado(this.semelhantes);
}
