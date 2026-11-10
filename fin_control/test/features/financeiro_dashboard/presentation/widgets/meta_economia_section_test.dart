import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/meta_economia_section.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

MetaEconomia _meta(String id, String nome, double valor) => MetaEconomia(
  id: id,
  usuarioId: 'u1',
  mes: 10,
  ano: 2026,
  valorMeta: valor,
  percentualAlerta: 80,
  nome: nome,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  Widget app({
    required List<MetaEconomia> metas,
    double economia = 1000,
    VoidCallback? onNova,
    ValueChanged<MetaEconomia>? onEditar,
    ValueChanged<MetaEconomia>? onExcluir,
  }) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: MetaEconomiaSection(
          metas: metas,
          economiaAtual: economia,
          onNova: onNova ?? () {},
          onEditar: onEditar ?? (_) {},
          onExcluir: onExcluir ?? (_) {},
        ),
      ),
    ),
  );

  group('MetaEconomiaSection', () {
    testWidgets(
      'empty: ClinicalEmptyState só na lista; título e "Nova meta" continuam',
      (t) async {
        await t.pumpWidget(app(metas: const []));

        expect(find.byType(ClinicalEmptyState), findsOneWidget);
        expect(find.text('Metas de Economia'), findsOneWidget);
        expect(find.text('Nova meta'), findsOneWidget);
      },
    );

    testWidgets('data: mostra um card por meta com nome e valor alvo', (
      t,
    ) async {
      await t.pumpWidget(
        app(
          metas: [
            _meta('a', 'Reserva', 5000),
            _meta('b', 'Congresso', 2000),
            _meta('c', 'Viagem', 8000),
          ],
        ),
      );

      expect(find.text('Reserva'), findsOneWidget);
      expect(find.text('Congresso'), findsOneWidget);
      expect(find.text('Viagem'), findsOneWidget);
      expect(find.byTooltip('Editar meta'), findsNWidgets(3));
      expect(find.byTooltip('Excluir meta'), findsNWidgets(3));
      expect(find.byType(ClinicalEmptyState), findsNothing);
    });

    testWidgets('metas são independentes: cada uma tem seu progresso', (
      t,
    ) async {
      // Economia de R$ 1.000: atinge a meta de R$ 1.000 (100%) e 25% da de R$ 4.000.
      await t.pumpWidget(
        app(
          metas: [_meta('a', 'Pequena', 1000), _meta('b', 'Grande', 4000)],
        ),
      );

      expect(find.text('100%'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('Meta atingida! Parabéns!'), findsOneWidget);
    });

    testWidgets('callbacks: nova, editar e excluir recebem a meta certa', (
      t,
    ) async {
      var novas = 0;
      MetaEconomia? editada;
      MetaEconomia? excluida;
      final reserva = _meta('a', 'Reserva', 5000);
      final congresso = _meta('b', 'Congresso', 2000);

      await t.pumpWidget(
        app(
          metas: [reserva, congresso],
          onNova: () => novas++,
          onEditar: (m) => editada = m,
          onExcluir: (m) => excluida = m,
        ),
      );

      await t.tap(find.text('Nova meta'));
      await t.tap(find.byTooltip('Editar meta').last);
      await t.tap(find.byTooltip('Excluir meta').first);

      expect(novas, 1);
      expect(editada, congresso);
      expect(excluida, reserva);
    });
  });
}
