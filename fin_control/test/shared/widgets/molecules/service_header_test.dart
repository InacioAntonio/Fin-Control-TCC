import 'package:fin_control/shared/widgets/molecules/service_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('local longo em tela estreita nao estoura (ellipsis)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ServiceHeader(
              nome: 'UTI',
              local:
                  'Hospital do Coração de Jesus e Santa Casa de Misericórdia',
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Local: Hospital'), findsOneWidget);
  });
}
