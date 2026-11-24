/// Utilitário responsável pelos cálculos matemáticos e métricas de meta de economia.
///
/// Centraliza regras numéricas e elimina números mágicos (magic numbers),
/// promovendo reusabilidade, testabilidade e manutenibilidade.
class MetaEconomiaUtils {
  MetaEconomiaUtils._();

  /// Valor base para limites inferiores (zero).
  static const double valorMinimo = 0.0;

  /// Limite inferior para a fração de progresso (0%).
  static const double progressoMinimo = 0.0;

  /// Limite superior para a fração de progresso (100% como proporção 1.0).
  static const double progressoMaximo = 1.0;

  /// Limite inferior para porcentagens (0.0%).
  static const double percentualMinimo = 0.0;

  /// Limite superior para porcentagens normatizadas (100.0%).
  static const double percentualMaximo = 100.0;

  /// Multiplicador para converter proporção (0.0 a 1.0) em percentual (0.0 a 100.0).
  static const double multiplicadorPercentual = 100.0;

  /// Limite superior infinito para clamps de valores monetários.
  static const double limiteSuperiorInfinito = double.infinity;

  /// Calcula a taxa/fração de progresso entre 0.0 e 1.0 para componentes de progresso visual.
  static double calcularProgresso({
    required double valorMeta,
    required double economiaAtual,
  }) {
    if (valorMeta <= valorMinimo) return progressoMinimo;
    return (economiaAtual / valorMeta).clamp(progressoMinimo, progressoMaximo);
  }

  /// Calcula o percentual atingido da meta (entre 0.0% e 100.0%).
  static double calcularPercentual({
    required double valorMeta,
    required double economiaAtual,
  }) {
    final progresso = calcularProgresso(
      valorMeta: valorMeta,
      economiaAtual: economiaAtual,
    );
    return (progresso * multiplicadorPercentual).clamp(
      percentualMinimo,
      percentualMaximo,
    );
  }

  /// Calcula o valor monetário que ainda resta para atingir a meta (nunca negativo).
  static double calcularValorFaltante({
    required double valorMeta,
    required double economiaAtual,
  }) {
    return (valorMeta - economiaAtual).clamp(
      valorMinimo,
      limiteSuperiorInfinito,
    );
  }

  /// Retorna as métricas consolidadas em uma única chamada.
  static MetaEconomiaCalculo calcularMetricas({
    required double valorMeta,
    required double economiaAtual,
  }) {
    final progresso = calcularProgresso(
      valorMeta: valorMeta,
      economiaAtual: economiaAtual,
    );
    final percentual = calcularPercentual(
      valorMeta: valorMeta,
      economiaAtual: economiaAtual,
    );
    final valorFaltante = calcularValorFaltante(
      valorMeta: valorMeta,
      economiaAtual: economiaAtual,
    );

    return MetaEconomiaCalculo(
      progresso: progresso,
      percentual: percentual,
      valorFaltante: valorFaltante,
    );
  }
}

/// Representa o resultado consolidado dos cálculos de uma meta de economia.
class MetaEconomiaCalculo {
  final double progresso;
  final double percentual;
  final double valorFaltante;

  const MetaEconomiaCalculo({
    required this.progresso,
    required this.percentual,
    required this.valorFaltante,
  });
}
