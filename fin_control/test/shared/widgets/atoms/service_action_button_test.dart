import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/shared/widgets/atoms/service_action_button.dart';

void main() {
  testWidgets('deve renderizar ServiceActionButton com ícone correto', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ServiceActionButton(
            icon: Icons.edit,
            color: Colors.blue,
            onPressed: () {},
            tooltip: 'Editar',
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.edit), findsOneWidget);
    expect(find.byType(ServiceActionButton), findsOneWidget);
  });

  testWidgets('deve chamar onPressed quando clicado', (
    WidgetTester tester,
  ) async {
    var wasPressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ServiceActionButton(
            icon: Icons.delete,
            color: Colors.red,
            onPressed: () => wasPressed = true,
            tooltip: 'Deletar',
          ),
        ),
      ),
    );

    await tester.tap(find.byType(ServiceActionButton));
    await tester.pump();

    expect(wasPressed, true);
  });
}
