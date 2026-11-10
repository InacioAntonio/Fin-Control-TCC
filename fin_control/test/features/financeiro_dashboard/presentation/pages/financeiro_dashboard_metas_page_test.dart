import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/pages/financeiro_dashboard_page.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/definir_meta_sheet.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/meta_economia_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/saldo_mes_section.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

MetaEconomia _meta(String id, String nome, double valor) => MetaEconomia(
  id: id,
  usuarioId: 'u1',
  mes: 10,
  ano: 2026,
  valorMeta: valor,
  percentualAlerta: 85,
  nome: nome,
);

class _FakeDashboard extends FinanceiroDashboardNotifier {
  _FakeDashboard(this._metas);

  final List<MetaEconomia> _metas;
  final excluidas = <String>[];

  @override
  Future<FinanceiroDashboardUiState> build() async =>
      FinanceiroDashboardUiState(
        mesAtual: DateTime(2026, 10, 1),
        data: DashboardData(
          totalReceitas: 0,
          totalDespesas: 0,
          despesasPorCategoria: const [],
          receitasPorHospital: const [],
          metas: _metas,
        ),
      );

  @override
  Future<void> excluirMeta(String id) async => excluidas.add(id);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  Future<_FakeDashboard> abrir(WidgetTester t, List<MetaEconomia> metas) async {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final fake = _FakeDashboard(metas);
    await t.pumpWidget(
      ProviderScope(
        retry: semRetryAutomatico,
        overrides: [financeiroDashboardProvider.overrideWith(() => fake)],
        child: const MaterialApp(home: FinanceiroDashboardPage()),
      ),
    );
    await t.pumpAndSettle();
    return fake;
  }

  testWidgets(
    'sem metas no mês: mantém saldo e "Nova meta"; empty só na região das metas',
    (t) async {
      await abrir(t, const []);

      expect(find.byType(SaldoMesSection), findsOneWidget);
      expect(find.byType(MetaEconomiaSection), findsOneWidget);
      expect(find.text('Nova meta'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MetaEconomiaSection),
          matching: find.byType(ClinicalEmptyState),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('"Nova meta" abre o sheet vazio de criação', (t) async {
    await abrir(t, [_meta('m1', 'Reserva', 5000)]);

    await t.tap(find.text('Nova meta'));
    await t.pumpAndSettle();

    expect(find.text('Nova Meta'), findsOneWidget);
    final sheet = t.widget<DefinirMetaSheet>(find.byType(DefinirMetaSheet));
    expect(sheet.metaId, isNull);
    expect(sheet.nomeAtual, isNull);
  });

  testWidgets('editar abre o sheet com os dados e o id da meta escolhida', (
    t,
  ) async {
    await abrir(t, [
      _meta('m1', 'Reserva', 5000),
      _meta('m2', 'Congresso', 2000),
    ]);

    await t.tap(find.byTooltip('Editar meta').last);
    await t.pumpAndSettle();

    expect(find.text('Editar Meta'), findsOneWidget);
    final sheet = t.widget<DefinirMetaSheet>(find.byType(DefinirMetaSheet));
    expect(sheet.metaId, 'm2');
    expect(sheet.nomeAtual, 'Congresso');
    expect(sheet.valorMetaAtual, 2000);
    expect(sheet.percentualAlertaAtual, 85);
  });

  testWidgets('excluir pede confirmação e só então apaga a meta escolhida', (
    t,
  ) async {
    final fake = await abrir(t, [
      _meta('m1', 'Reserva', 5000),
      _meta('m2', 'Congresso', 2000),
    ]);

    await t.tap(find.byTooltip('Excluir meta').first);
    await t.pumpAndSettle();

    expect(find.text('Excluir meta "Reserva"?'), findsOneWidget);
    expect(fake.excluidas, isEmpty);

    await t.tap(find.text('Excluir'));
    await t.pumpAndSettle();

    expect(fake.excluidas, ['m1']);
  });

  testWidgets('cancelar a confirmação não apaga nada', (t) async {
    final fake = await abrir(t, [_meta('m1', 'Reserva', 5000)]);

    await t.tap(find.byTooltip('Excluir meta'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();

    expect(fake.excluidas, isEmpty);
    expect(find.text('Reserva'), findsOneWidget);
  });
}
