import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/shared/widgets/molecules/service_header.dart';
import 'package:fin_control/shared/widgets/molecules/service_footer.dart';

void main() {
  group('ServiceHeader', () {
    testWidgets('deve exibir "Local: hospital x" em vez de "Cliente:"', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceHeader(
              nome: 'UTI Adulto',
              local: 'Hospital Municipal',
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('UTI Adulto'), findsOneWidget);
      expect(find.text('Local: Hospital Municipal'), findsOneWidget);
      expect(find.textContaining('Cliente:'), findsNothing);
    });

    testWidgets(
      'deve exibir "Local não informado" se local for nulo ou vazio',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ServiceHeader(
                nome: 'Plantão Extra',
                local: null,
                onEdit: () {},
                onDelete: () {},
              ),
            ),
          ),
        );

        expect(find.text('Local não informado'), findsOneWidget);
        expect(find.text('Remoto'), findsNothing);
      },
    );
  });

  group('ServiceFooter', () {
    testWidgets('deve exibir botão de ação rápida com label "Plantão"', (
      tester,
    ) async {
      var clicou = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceFooter(
              valorBase: 1200.0,
              onRegistrarPlantao: () => clicou = true,
            ),
          ),
        ),
      );

      expect(find.text('Plantão'), findsOneWidget);
      expect(find.text('Receita'), findsNothing);

      await tester.tap(find.text('Plantão'));
      await tester.pump();

      expect(clicou, isTrue);
    });
  });
}
