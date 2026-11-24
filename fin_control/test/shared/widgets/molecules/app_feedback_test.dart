import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _mostrar(
  WidgetTester tester,
  void Function(ScaffoldMessengerState m) acao,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => acao(ScaffoldMessenger.of(context)),
            child: const Text('disparar'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('disparar'));
  await tester.pump();
}

Color _fundo(WidgetTester tester) {
  final caixa = tester.widget<Container>(
    find.descendant(
      of: find.byType(FeedbackConteudo),
      matching: find.byType(Container),
    ),
  );
  return (caixa.decoration! as BoxDecoration).color!;
}

void main() {
  testWidgets('sucesso: ✓ verde e a mensagem', (tester) async {
    await _mostrar(tester, (m) => m.mostrarSucesso('Plantão registrado'));
    expect(find.text('Plantão registrado'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(_fundo(tester), AppColors.secondaryContainer);
  });

  testWidgets('erro: ícone de erro em vermelho-claro', (tester) async {
    await _mostrar(tester, (m) => m.mostrarErro('Sem conexão com a internet.'));
    expect(find.byIcon(Icons.error_rounded), findsOneWidget);
    expect(_fundo(tester), AppColors.errorContainer);
  });

  testWidgets('aviso: ícone de informação', (tester) async {
    await _mostrar(tester, (m) => m.mostrarAviso('Ainda não disponível.'));
    expect(find.byIcon(Icons.info_rounded), findsOneWidget);
  });

  testWidgets('sucesso e erro nunca têm a mesma cor', (tester) async {
    await _mostrar(tester, (m) => m.mostrarSucesso('ok'));
    final sucesso = _fundo(tester);
    await _mostrar(tester, (m) => m.mostrarErro('falhou'));
    expect(_fundo(tester), isNot(sucesso));
  });

  testWidgets('um novo aviso substitui o anterior (não empilha)', (
    tester,
  ) async {
    await _mostrar(tester, (m) {
      m.mostrarErro('primeiro');
      m.mostrarSucesso('segundo');
    });
    await tester.pumpAndSettle();
    expect(find.text('segundo'), findsOneWidget);
    expect(find.text('primeiro'), findsNothing);
  });
}
