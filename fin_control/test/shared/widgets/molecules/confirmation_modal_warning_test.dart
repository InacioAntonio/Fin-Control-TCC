import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';

void main() {
  Future<bool?> abrir(WidgetTester tester) async {
    bool? resultado;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                resultado = await context.showWarningConfirmation(
                  title: 'Plantão parecido já cadastrado',
                  description: 'Quer cadastrar outro mesmo assim?',
                  confirmText: 'Cadastrar mesmo assim',
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return resultado;
  }

  testWidgets('mostra ícone de alerta âmbar, título e botões', (tester) async {
    await abrir(tester);

    expect(find.text('Plantão parecido já cadastrado'), findsOneWidget);
    expect(find.text('Quer cadastrar outro mesmo assim?'), findsOneWidget);
    expect(find.text('Cadastrar mesmo assim'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);

    final icone = tester.widget<Icon>(find.byIcon(Icons.warning_amber_rounded));
    expect(icone.color, AppColors.tertiary);

    final botao = tester.widget<FilledButton>(find.byType(FilledButton));
    final fundo = botao.style!.backgroundColor!.resolve({});
    expect(fundo, AppColors.tertiary);
  });

  testWidgets('Cancelar devolve false', (tester) async {
    bool? resultado;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => resultado = await context
                  .showWarningConfirmation(title: 't', description: 'd'),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(resultado, isFalse);
  });

  testWidgets('confirmar devolve true', (tester) async {
    bool? resultado;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  resultado = await context.showWarningConfirmation(
                    title: 't',
                    description: 'd',
                    confirmText: 'Seguir',
                  ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();

    expect(resultado, isTrue);
  });
}
