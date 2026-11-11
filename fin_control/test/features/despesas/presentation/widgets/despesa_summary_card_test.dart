import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_summary_card.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  Widget wrap(Widget child) => MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  testWidgets('título diz o mês e o valor tem separador de milhar', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        DespesaSummaryCard(
          mes: DateTime(2026, 11),
          totalMes: 1383.96,
          categoriaMaiorGasto: 'Transporte',
          valorMaiorGasto: 1000,
        ),
      ),
    );

    expect(find.text('Total de novembro'), findsOneWidget);
    expect(find.textContaining('1.383,96'), findsOneWidget);
    expect(find.textContaining('1.000,00'), findsOneWidget);
    expect(find.textContaining('Filtro atual'), findsNothing);
  });

  testWidgets('com filtro ativo mostra o total filtrado (R7)', (tester) async {
    await tester.pumpWidget(
      wrap(
        DespesaSummaryCard(
          mes: DateTime(2026, 11),
          totalMes: 500,
          filtroAtivo: true,
          totalFiltrado: 120,
          quantidadeFiltrada: 2,
        ),
      ),
    );

    expect(find.textContaining('500,00'), findsOneWidget);
    expect(find.textContaining('Filtro atual:'), findsOneWidget);
    expect(find.textContaining('120,00 em 2 despesas'), findsOneWidget);
  });
}
