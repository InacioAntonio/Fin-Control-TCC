import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/shared/widgets/atoms/service_tag.dart';

void main() {
  testWidgets('deve renderizar ServiceTag com texto correto', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ServiceTag(text: 'Cobrança Padrão'),
        ),
      ),
    );

    expect(find.text('Cobrança Padrão'), findsOneWidget);
    expect(find.byType(ServiceTag), findsOneWidget);
  });

  testWidgets('deve ter border radius circular', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ServiceTag(text: 'Teste'),
        ),
      ),
    );

    final container = tester.widget<Container>(find.byType(Container));
    final decoration = container.decoration as BoxDecoration;
    
    expect(decoration.borderRadius, BorderRadius.circular(100));
  });
}
