import 'package:fin_control/features/despesas/domain/entities/despesa.dart';

/// Fonte única dos totais de uma lista de despesas (docs/RULES.md, R2/R3).
///
/// Não filtra por mês: quem chama passa a lista já recortada. Usada pela tela
/// de Despesas, pelo resumo da Home e por [ResultadoMensal].
class TotaisDespesas {
  final double total;
  final int quantidade;

  /// Categoria com maior soma (`null` se a lista estiver vazia).
  final String? categoriaMaiorGasto;
  final double? valorMaiorGasto;

  const TotaisDespesas({
    required this.total,
    required this.quantidade,
    this.categoriaMaiorGasto,
    this.valorMaiorGasto,
  });

  static const zero = TotaisDespesas(total: 0, quantidade: 0);

  factory TotaisDespesas.calcular(Iterable<Despesa> despesas) {
    var total = 0.0;
    var quantidade = 0;
    final porCategoria = <String, double>{};

    for (final d in despesas) {
      total += d.valor;
      quantidade++;
      final nome = d.categoria.nome;
      porCategoria[nome] = (porCategoria[nome] ?? 0) + d.valor;
    }

    String? maiorNome;
    double? maiorValor;
    for (final e in porCategoria.entries) {
      if (maiorValor == null || e.value > maiorValor) {
        maiorNome = e.key;
        maiorValor = e.value;
      }
    }

    return TotaisDespesas(
      total: total,
      quantidade: quantidade,
      categoriaMaiorGasto: maiorNome,
      valorMaiorGasto: maiorValor,
    );
  }
}
