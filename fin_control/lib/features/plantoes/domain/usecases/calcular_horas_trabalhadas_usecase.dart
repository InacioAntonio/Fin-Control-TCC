/// UseCase para cálculo da carga horária de plantão.
/// Suporta plantões diurnos e noturnos com virada de dia/meia-noite.
class CalcularHorasTrabalhadasUseCase {
  const CalcularHorasTrabalhadasUseCase();

  /// Calcula a duração em horas (com fração decimal) entre [entrada] e [saida].
  ///
  /// Se [saida] for menor ou igual a [entrada], assume que a saída ocorreu no dia seguinte.
  double call({required DateTime entrada, required DateTime saida}) {
    DateTime saidaAjustada = saida;

    if (saida.isBefore(entrada) || saida.isAtSameMomentAs(entrada)) {
      saidaAjustada = saida.add(const Duration(days: 1));
    }

    final diferencaMinutos = saidaAjustada.difference(entrada).inMinutes;
    final horas = diferencaMinutos / 60.0;

    // Arredonda para 2 casas decimais para consistência monetária/operacional
    return double.parse(horas.toStringAsFixed(2));
  }
}
