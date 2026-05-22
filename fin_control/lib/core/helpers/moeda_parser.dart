import 'package:intl/intl.dart';

double parseMoeda(String texto) {
  if (texto.isEmpty) return 0;
  try {
    return NumberFormat.currency(locale: 'pt_BR').parse(texto).toDouble();
  } catch (_) {
    // Fallback: keep digits and the last comma/dot as decimal separator.
    // Strip any character that is not a digit, comma, or dot first.
    final soDigitos = texto.replaceAll(RegExp(r'[^\d,.]'), '');

    // Determine decimal separator by which appears last.
    final ultimaVirgula = soDigitos.lastIndexOf(',');
    final ultimoPonto = soDigitos.lastIndexOf('.');

    String normalizado;
    if (ultimaVirgula > ultimoPonto) {
      // BR format: dots are thousands separators, comma is decimal.
      normalizado = soDigitos.replaceAll('.', '').replaceAll(',', '.');
    } else if (ultimoPonto > ultimaVirgula) {
      // Ambiguous: dot is last separator. Treat as BR thousands (not decimal)
      // if it is followed by exactly 3 digits (e.g. "1.200", "1.200.000").
      // Otherwise treat as EN decimal separator (e.g. "1200.50").
      final afterLastDot = soDigitos.substring(ultimoPonto + 1);
      if (RegExp(r'^\d{3}$').hasMatch(afterLastDot)) {
        // BR thousands — remove dots, no decimal part.
        normalizado = soDigitos.replaceAll('.', '');
      } else {
        // EN decimal — remove thousands commas, keep dot.
        normalizado = soDigitos.replaceAll(',', '');
      }
    } else {
      // No separator or only digits.
      normalizado = soDigitos;
    }

    return double.tryParse(normalizado) ?? 0;
  }
}
