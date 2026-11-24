import 'package:fin_control/shared/widgets/molecules/resumo_mes_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Par de cards na largura do emulador (1080 px / 2,625 = 411 dp, com as
/// margens de 24 da tela), com fonte de acessibilidade [escala].
Future<void> _montar(
  WidgetTester tester, {
  required String valorEsquerda,
  required String valorDireita,
  double escala = 1.0,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(411, 914),
          textScaler: TextScaler.linear(escala),
        ),
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Align(
              alignment: Alignment.topCenter,
              child: ResumoMesCardsPar(
                esquerda: ResumoMesCard(
                  titulo: 'Previsto em setembro',
                  valor: valorEsquerda,
                  subtitulo: '12 plantões · R\$ 9.840,00 recebidos',
                  icone: Icons.work_outline,
                  cor: Colors.blue,
                ),
                direita: ResumoMesCard(
                  titulo: 'Despesas em setembro',
                  valor: valorDireita,
                  subtitulo: '1 despesa',
                  icone: Icons.receipt_long_outlined,
                  cor: Colors.red,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('títulos longos não estouram a largura', (tester) async {
    await _montar(
      tester,
      valorEsquerda: r'R$ 1.383,96',
      valorDireita: r'R$ 63,00',
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Previsto em setembro'), findsOneWidget);
  });

  testWidgets('valor alto cabe numa linha (diminui em vez de quebrar)', (
    tester,
  ) async {
    await _montar(
      tester,
      valorEsquerda: r'R$ 123.456,78',
      valorDireita: r'R$ 98.765,43',
    );
    expect(tester.takeException(), isNull);
    final valor = tester.widget<Text>(find.text(r'R$ 123.456,78'));
    expect(valor.maxLines, 1);
  });

  testWidgets('fonte de acessibilidade 1,3x: nada estoura', (tester) async {
    await _montar(
      tester,
      valorEsquerda: r'R$ 123.456,78',
      valorDireita: r'R$ 63,00',
      escala: 1.3,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('os dois cards têm a mesma altura', (tester) async {
    await _montar(
      tester,
      valorEsquerda: r'R$ 1.383,96',
      valorDireita: r'R$ 63,00',
    );
    final cards = find.byType(ResumoMesCard);
    expect(
      tester.getSize(cards.at(0)).height,
      tester.getSize(cards.at(1)).height,
    );
  });
}
