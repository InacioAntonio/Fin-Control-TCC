import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/relatorios/presentation/pages/exportar_relatorios_page.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/relatorio_export_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _TiposVazios extends TiposServicoNotifier {
  @override
  Future<List<TipoServico>> build() async => const [];
}

/// Abre o catálogo na tela do emulador (1080x2400, densidade 2,625).
Future<void> _abrirCatalogo(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: semRetryAutomatico,
      overrides: [tiposServicoProvider.overrideWith(_TiposVazios.new)],
      child: MaterialApp(
        home: ExportarRelatoriosPage(mesPadrao: DateTime(2026, 10)),
      ),
    ),
  );
}

void main() {
  setUpAll(() async => initializeDateFormatting('pt_BR', null));

  testWidgets('catálogo: título, período padrão e os 6 relatórios na ordem', (
    tester,
  ) async {
    await _abrirCatalogo(tester);

    expect(find.text('Exportar relatórios'), findsOneWidget);
    expect(
      find.text('Escolha o que você quer levar para a planilha'),
      findsOneWidget,
    );
    expect(find.text('Período padrão: outubro/2026'), findsOneWidget);

    // Ordem na primeira tela.
    double topo(String t) => tester.getTopLeft(find.text(t)).dy;
    expect(topo('Plantões'), lessThan(topo('Pagamentos e glosas')));
    expect(topo('Pagamentos e glosas'), lessThan(topo('Por serviço')));

    // O resto aparece rolando, e o Completo é o último.
    await tester.scrollUntilVisible(find.text('Completo'), 100);
    expect(topo('Balanço mensal'), lessThan(topo('Completo')));
    expect(
      tester
          .widget<RelatorioExportCard>(find.byType(RelatorioExportCard).last)
          .titulo,
      'Completo',
    );
  });

  testWidgets('formatos: 5 relatórios em XLSX e CSV; Completo só XLSX', (
    tester,
  ) async {
    await _abrirCatalogo(tester);

    for (final titulo in [
      'Plantões',
      'Pagamentos e glosas',
      'Por serviço',
      'Despesas',
      'Balanço mensal',
      'Completo',
    ]) {
      await tester.scrollUntilVisible(find.text(titulo), 100);
      final card = tester.widget<RelatorioExportCard>(
        find.ancestor(
          of: find.text(titulo),
          matching: find.byType(RelatorioExportCard),
        ),
      );
      expect(
        card.formatos,
        titulo == 'Completo' ? ['Só XLSX'] : ['XLSX', 'CSV'],
        reason: titulo,
      );
      expect(card.destaque, titulo == 'Completo', reason: titulo);
    }
    expect(find.text('Só XLSX'), findsOneWidget);
  });

  testWidgets('descrição em até 2 linhas, sem cortar em 1 (ajuste ao Stitch)', (
    tester,
  ) async {
    await _abrirCatalogo(tester);
    final descricao = tester.widget<Text>(
      find.text(
        'Quanto cada local rendeu: plantões, previsto, recebido e em aberto',
      ),
    );
    expect(descricao.maxLines, 2);
  });

  testWidgets('tocar em Plantões abre a folha de filtros', (tester) async {
    await _abrirCatalogo(tester);
    await tester.tap(find.text('Plantões'));
    await tester.pumpAndSettle();

    expect(find.text('Gerar planilha'), findsOneWidget);
    expect(
      find.text('Cada plantão com valor esperado, recebido, glosa e status'),
      findsNWidgets(2), // card ao fundo + subtítulo da folha
    );
  });

  testWidgets('tocar no Completo abre a folha dele', (tester) async {
    await _abrirCatalogo(tester);
    await tester.scrollUntilVisible(find.text('Completo'), 100);
    await tester.tap(find.text('Completo'));
    await tester.pumpAndSettle();

    expect(find.text('Gerar planilha'), findsOneWidget);
    expect(
      find.text('Todas as tabelas em abas de um único arquivo'),
      findsNWidgets(2), // card ao fundo + subtítulo da folha
    );
  });

  test('rota recebe o mês de Relatórios como período padrão', () {
    final rota =
        AppRouter.onGenerateRoute(
              RouteSettings(
                name: AppRoutes.exportarRelatorios,
                arguments: DateTime(2026, 3),
              ),
            )
            as MaterialPageRoute;
    final pagina = rota.builder(_FakeContext()) as ExportarRelatoriosPage;
    expect(pagina.mesPadrao, DateTime(2026, 3));
  });
}

class _FakeContext extends Fake implements BuildContext {}
