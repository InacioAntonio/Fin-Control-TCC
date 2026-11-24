import 'package:fin_control/shared/widgets/molecules/service_footer.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Monta [filho] na largura do emulador (411 dp) com fonte [escala].
/// Estouro de largura vira exceção e derruba o teste.
Future<void> _naTelaDoCelular(
  WidgetTester tester,
  Widget filho, {
  required double escala,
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
        child: Scaffold(body: filho),
      ),
    ),
  );
}

void main() {
  for (final escala in [1.0, 1.3, 1.5]) {
    testWidgets('barra de navegação não estoura (fonte ${escala}x)', (
      tester,
    ) async {
      await _naTelaDoCelular(
        tester,
        const Align(
          alignment: Alignment.bottomCenter,
          child: BottomNavBarOrganism(currentIndex: 4),
        ),
        escala: escala,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('FINANCEIRO'), findsOneWidget);
    });

    testWidgets('rodapé do card de serviço não estoura (fonte ${escala}x)', (
      tester,
    ) async {
      await _naTelaDoCelular(
        tester,
        Padding(
          // Margens da tela + do card (como em Serviços).
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: ServiceFooter(
            valorBase: 12345.67,
            onVerPendentes: () {},
            onRegistrarPlantao: () {},
          ),
        ),
        escala: escala,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Pendentes'), findsOneWidget);
      expect(find.text('Plantão'), findsOneWidget);
    });
  }
}
