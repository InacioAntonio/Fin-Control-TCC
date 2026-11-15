import 'package:intl/intl.dart';

final _formatoCampo = NumberFormat('#,##0.00', 'pt_BR');

/// Texto para pré-preencher um campo de valor em pt-BR: 1234.5 → "1.234,50".
/// Inverso de [tryParseMoeda].
String formatarMoedaCampo(double valor) => _formatoCampo.format(valor);

double? tryParseMoeda(String texto) {
  final trimmed = texto.trim();
  if (trimmed.isEmpty) return null;
  // Strip any character that is not a digit, comma, or dot.
  final soDigitos = trimmed.replaceAll(RegExp(r'[^\d,.]'), '');
  if (soDigitos.isEmpty) return null;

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

  return double.tryParse(normalizado);
}

double parseMoeda(String texto) {
  return tryParseMoeda(texto) ?? 0.0;
}
