import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/totais_despesas.dart';

void main() {
  Despesa despesa(String categoria, double valor) => Despesa(
    id: '$categoria-$valor',
    usuarioId: 'u1',
    categoria: CategoriaDespesa(
      id: categoria,
      usuarioId: 'u1',
      nome: categoria,
    ),
    descricao: 'x',
    valor: valor,
    data: DateTime(2026, 11, 5),
  );

  test('lista vazia → zero e sem maior categoria', () {
    final t = TotaisDespesas.calcular(const []);
    expect(t.total, 0);
    expect(t.quantidade, 0);
    expect(t.categoriaMaiorGasto, isNull);
    expect(t.valorMaiorGasto, isNull);
  });

  test('soma total e acha a categoria de maior gasto', () {
    final t = TotaisDespesas.calcular([
      despesa('Transporte', 40),
      despesa('Alimentação', 100),
      despesa('Transporte', 70),
    ]);
    expect(t.total, 210);
    expect(t.quantidade, 3);
    expect(t.categoriaMaiorGasto, 'Transporte');
    expect(t.valorMaiorGasto, 110);
  });
}
