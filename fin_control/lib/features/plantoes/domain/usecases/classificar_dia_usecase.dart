import 'package:fin_control/features/plantoes/domain/entities/tabela_valor.dart';

/// Classifica uma data em [DiaTipo.feriado], [DiaTipo.fimDeSemana] ou [DiaTipo.util].
/// Contempla feriados nacionais brasileiros (fixos e móveis baseados na Páscoa).
class ClassificarDiaUseCase {
  const ClassificarDiaUseCase();

  DiaTipo call(DateTime data) {
    if (_isFeriadoNacional(data)) {
      return DiaTipo.feriado;
    }

    if (data.weekday == DateTime.saturday || data.weekday == DateTime.sunday) {
      return DiaTipo.fimDeSemana;
    }

    return DiaTipo.util;
  }

  bool _isFeriadoNacional(DateTime data) {
    final ano = data.year;
    final mes = data.month;
    final dia = data.day;

    // Feriados Nacionais Fixos no Brasil (Lei nº 10.607/2002 e Lei nº 14.759/2023)
    final feriadosFixos = <int, Set<int>>{
      1: {1}, // 01/01 - Confraternização Universal
      4: {21}, // 21/04 - Tiradentes
      5: {1}, // 01/05 - Dia do Trabalho
      9: {7}, // 07/09 - Independência do Brasil
      10: {12}, // 12/10 - Nossa Senhora Aparecida
      11: {
        2,
        15,
        20,
      }, // 02/11 - Finados, 15/11 - Proclamação da República, 20/11 - Dia da Consciência Negra
      12: {25}, // 25/12 - Natal
    };

    if (feriadosFixos.containsKey(mes) && feriadosFixos[mes]!.contains(dia)) {
      return true;
    }

    // Feriados Móveis (baseados na Páscoa - Algoritmo de Meeus/Jones/Butcher)
    final pascoa = _calcularPascoa(ano);
    final carnavalSegunda = pascoa.subtract(const Duration(days: 48));
    final carnavalTerca = pascoa.subtract(const Duration(days: 47));
    final sextaFeiraSanta = pascoa.subtract(const Duration(days: 2));
    final corpusChristi = pascoa.add(const Duration(days: 60));

    final feriadosMoveis = [
      carnavalSegunda,
      carnavalTerca,
      sextaFeiraSanta,
      pascoa,
      corpusChristi,
    ];

    for (final feriado in feriadosMoveis) {
      if (feriado.year == ano && feriado.month == mes && feriado.day == dia) {
        return true;
      }
    }

    return false;
  }

  DateTime _calcularPascoa(int ano) {
    final a = ano % 19;
    final b = ano ~/ 100;
    final c = ano % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final mes = (h + l - 7 * m + 114) ~/ 31;
    final dia = ((h + l - 7 * m + 114) % 31) + 1;

    return DateTime(ano, mes, dia);
  }
}
