import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/organisms/clinical_page_scaffold.dart';

void main() {
  group('ClinicalAppBar', () {
    testWidgets('deve renderizar o título corretamente com elevation 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: ClinicalAppBar(title: 'Tela Teste', showBackButton: false),
          ),
        ),
      );

      expect(find.text('Tela Teste'), findsOneWidget);
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.elevation, 0);
      expect(appBar.scrolledUnderElevation, 0);
      expect(appBar.toolbarHeight, 64.0);
    });

    testWidgets('deve renderizar ações quando fornecidas', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: ClinicalAppBar(
              title: 'Filtro Teste',
              actions: [
                IconButton(
                  icon: const Icon(Icons.filter_alt),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.filter_alt), findsOneWidget);
    });
  });

  group('ClinicalPageScaffold', () {
    testWidgets('deve renderizar corpo com padding padrão de 16 e SafeArea', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ClinicalPageScaffold(body: Text('Conteúdo Teste')),
        ),
      );

      expect(find.text('Conteúdo Teste'), findsOneWidget);
      expect(find.byType(SafeArea), findsOneWidget);

      final paddingFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Padding &&
            widget.padding == const EdgeInsets.symmetric(horizontal: 16.0),
      );
      expect(paddingFinder, findsOneWidget);
    });

    testWidgets(
      'deve incluir RefreshIndicator quando onRefresh for fornecido',
      (tester) async {
        var refreshed = false;
        await tester.pumpWidget(
          MaterialApp(
            home: ClinicalPageScaffold(
              onRefresh: () async {
                refreshed = true;
              },
              body: const Text('Com Refresh'),
            ),
          ),
        );

        expect(find.byType(RefreshIndicator), findsOneWidget);
        expect(find.text('Com Refresh'), findsOneWidget);

        // Simular drag refresh
        await tester.fling(
          find.text('Com Refresh'),
          const Offset(0.0, 300.0),
          1000.0,
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(refreshed, isTrue);
      },
    );
  });
}
