import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/main.dart';

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    await tester.pumpWidget(const FinControlApp());
    expect(find.text('Sanctuary'), findsOneWidget);
  });
}
