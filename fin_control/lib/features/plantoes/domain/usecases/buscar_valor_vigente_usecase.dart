import 'package:fin_control/features/plantoes/domain/entities/tabela_valor.dart';

/// Localiza a taxa horária vigente na tabela de valores de um hospital
/// correspondente à combinação de Turno, Tipo de Dia e Modalidade na data indicada.
class BuscarValorVigenteUseCase {
  const BuscarValorVigenteUseCase();

  double? call({
    required List<TabelaValor> tabela,
    required TurnoPlantao turno,
    required DiaTipo diaTipo,
    required ModalidadePlantao modalidade,
    required DateTime data,
  }) {
    // 1. Procura combinação exata (Turno + DiaTipo + Modalidade) com vigência ativa
    for (final item in tabela) {
      if (item.turno == turno &&
          item.diaTipo == diaTipo &&
          item.modalidade == modalidade &&
          item.isVigenteEm(data)) {
        return item.valorHora;
      }
    }

    // 2. Fallback: Procura combinação por Turno + DiaTipo (qualquer modalidade presencial)
    for (final item in tabela) {
      if (item.turno == turno &&
          item.diaTipo == diaTipo &&
          item.isVigenteEm(data)) {
        return item.valorHora;
      }
    }

    // 3. Fallback: Procura qualquer valor vigente para o Turno
    for (final item in tabela) {
      if (item.turno == turno && item.isVigenteEm(data)) {
        return item.valorHora;
      }
    }

    return null;
  }
}
