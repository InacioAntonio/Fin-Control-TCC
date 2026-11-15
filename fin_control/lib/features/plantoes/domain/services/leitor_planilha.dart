import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';

/// Lê um `.xlsx` ou `.csv` e devolve as linhas como estão no arquivo,
/// incluindo as vazias (para o número da linha bater com o Excel). Cada
/// célula é `String`, `num`, `DateTime` ou `null`. Fórmula vira texto
/// começando com `=` (o valor calculado não vem no arquivo).
///
/// Lança [PlanilhaInvalida] se o arquivo não puder ser lido (RF-09).
abstract interface class ILeitorPlanilha {
  List<List<Object?>> ler(ArquivoPlanilha arquivo);
}

/// Abre o seletor de arquivos do celular (.xlsx/.csv). `null` se o médico
/// fechou sem escolher.
abstract interface class ISeletorPlanilha {
  Future<ArquivoPlanilha?> escolher();
}
