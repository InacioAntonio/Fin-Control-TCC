import 'dart:io';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_despesas_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_plantoes_entity.dart';
import 'package:fin_control/features/relatorios/presentation/pages/relatorios_page.dart';
import 'package:fin_control/features/relatorios/presentation/providers/relatorios_providers.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/error_view.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/filtros_section.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/loading_view.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/tabela_itens_section.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  Widget createWidgetUnderTest({List<dynamic> overrides = const []}) {
    return ProviderScope(
      retry: semRetryAutomatico,
      overrides: overrides.cast(),
      child: const MaterialApp(home: RelatoriosPage()),
    );
  }

  group('RelatoriosPage - Contrato dos 4 Estados (Riverpod)', () {
    testWidgets(
      '1. Loading: exibe LoadingView durante carregamento dos relatórios',
      (tester) async {
        final completer = Completer<RelatoriosUiState>();

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              relatoriosProvider.overrideWith(
                () => _MockRelatoriosNotifier(
                  const AsyncValue.loading(),
                  loadingCompleter: completer,
                ),
              ),
            ],
          ),
        );

        expect(find.byType(LoadingView), findsOneWidget);
        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(find.text('Carregando relatórios...'), findsOneWidget);
        // LEI 4: exportar disponível mesmo carregando.
        expect(find.byTooltip('Exportar'), findsOneWidget);

        completer.complete(
          RelatoriosUiState(
            relatorioDespesas: RelatorioDespesasEntity(
              mes: DateTime.now(),
              total: 0,
              quantidade: 0,
              porCategoria: {},
              itens: [],
            ),
            relatorioPlantoes: RelatorioPlantoesEntity(
              mes: DateTime.now(),
              total: 0,
              totalRecebido: 0,
              quantidade: 0,
              horasTrabalhadas: 0,
              porTipoServico: {},
              itens: [],
            ),
            mesSelecionado: DateTime.now(),
          ),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets('2. Error: exibe ErrorView com mensagem e botão de retry', (
      tester,
    ) async {
      final notifier = _MockRelatoriosNotifier(
        const AsyncValue.error(
          SocketException('Failed host lookup'),
          StackTrace.empty,
        ),
      );

      await tester.pumpWidget(
        createWidgetUnderTest(
          overrides: [relatoriosProvider.overrideWith(() => notifier)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(
        find.text(
          'Sem conexão com a internet. Verifique sua rede e tente novamente.',
        ),
        findsOneWidget,
      );
      expect(find.text('Tentar novamente'), findsOneWidget);

      await tester.tap(find.text('Tentar novamente'));
      await tester.pump();

      expect(notifier.recarregarChamado, isTrue);
    });

    testWidgets(
      '3. Empty: em mês sem dados, Cabeçalho e FiltrosSection CONTINUAM VISÍVEIS e exibe ClinicalEmptyState',
      (tester) async {
        final mesTeste = DateTime(2026, 10, 1);
        final nomeMesEsperado = DateFormat(
          'MMMM yyyy',
          'pt_BR',
        ).format(mesTeste).toUpperCase();

        final emptyState = RelatoriosUiState(
          relatorioDespesas: RelatorioDespesasEntity(
            mes: mesTeste,
            total: 0.0,
            quantidade: 0,
            porCategoria: {},
            itens: [],
          ),
          relatorioPlantoes: RelatorioPlantoesEntity(
            mes: mesTeste,
            total: 0.0,
            totalRecebido: 0.0,
            quantidade: 0,
            horasTrabalhadas: 0.0,
            porTipoServico: {},
            itens: [],
          ),
          comparativo: null,
          mesSelecionado: mesTeste,
        );

        final notifier = _MockRelatoriosNotifier(AsyncValue.data(emptyState));

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [relatoriosProvider.overrideWith(() => notifier)],
          ),
        );
        await tester.pumpAndSettle();

        // Cabeçalho e seletor intactos
        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(find.text('Relatórios'), findsOneWidget);
        expect(find.byType(FiltrosSection), findsOneWidget);
        expect(find.text(nomeMesEsperado), findsOneWidget);
        // LEI 4: exportar disponível com o mês vazio.
        expect(find.byTooltip('Exportar'), findsOneWidget);

        // Empty State visível
        expect(find.byType(ClinicalEmptyState), findsOneWidget);
        expect(
          find.text('Nenhum registro encontrado para este período.'),
          findsOneWidget,
        );

        // LEI 4: cards de resumo continuam visíveis (zerados); só a tabela
        // de detalhamento dá lugar ao ClinicalEmptyState.
        expect(find.byType(ResumoCardsSection), findsOneWidget);
        expect(find.text('Saldo de outubro'), findsOneWidget);
        expect(find.textContaining('0 plantões'), findsOneWidget);
        expect(find.byType(TabelaItensSection), findsNothing);

        // Seletor de mês permanece interativo
        expect(find.byIcon(Icons.chevron_left), findsOneWidget);
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();

        expect(notifier.mesSelecionadoChamado, isNotNull);
        expect(notifier.mesSelecionadoChamado!.month, equals(9));
      },
    );

    testWidgets(
      '4. Data: exibe ResumoCardsSection e TabelaItensSection com totais corretos',
      (tester) async {
        final mesTeste = DateTime(2026, 10, 1);

        final dataState = RelatoriosUiState(
          relatorioDespesas: RelatorioDespesasEntity(
            mes: mesTeste,
            total: 1250.0,
            quantidade: 2,
            porCategoria: {'Alimentação': 250.0, 'Transporte': 1000.0},
            itens: [
              ItemDespesaRelatorio(
                id: 'd1',
                descricao: 'Combustível',
                categoria: 'Transporte',
                valor: 1000.0,
                data: DateTime(2026, 10, 5),
              ),
              ItemDespesaRelatorio(
                id: 'd2',
                descricao: 'Almoço',
                categoria: 'Alimentação',
                valor: 250.0,
                data: DateTime(2026, 10, 10),
              ),
            ],
          ),
          relatorioPlantoes: RelatorioPlantoesEntity(
            mes: mesTeste,
            total: 3500.0,
            totalRecebido: 3500.0,
            quantidade: 2,
            horasTrabalhadas: 24.0,
            porTipoServico: {'Plantão UTI': 3500.0},
            itens: [
              ItemPlantaoRelatorio(
                id: 'p1',
                tipoServico: 'Plantão UTI',
                data: DateTime(2026, 10, 8),
                valor: 1750.0,
                quantidade: 12.0,
              ),
              ItemPlantaoRelatorio(
                id: 'p2',
                tipoServico: 'Plantão UTI',
                data: DateTime(2026, 10, 15),
                valor: 1750.0,
                quantidade: 12.0,
              ),
            ],
          ),
          comparativo: null,
          mesSelecionado: mesTeste,
        );

        final notifier = _MockRelatoriosNotifier(AsyncValue.data(dataState));

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [relatoriosProvider.overrideWith(() => notifier)],
          ),
        );
        await tester.pumpAndSettle();

        // Componentes da tela
        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(find.byType(FiltrosSection), findsOneWidget);
        expect(find.byType(ResumoCardsSection), findsOneWidget);
        expect(find.byType(TabelaItensSection), findsOneWidget);
        expect(find.byType(ClinicalEmptyState), findsNothing);

        // Conteúdo
        expect(find.text('Saldo de outubro'), findsOneWidget);
        expect(find.text('Previsto em outubro'), findsOneWidget);
        expect(find.text('Despesas em outubro'), findsOneWidget);
        expect(find.text('Detalhamento de Despesas'), findsOneWidget);
        expect(find.text('Combustível'), findsOneWidget);
        expect(find.text('Almoço'), findsOneWidget);
      },
    );
  });
}

class _MockRelatoriosNotifier extends RelatoriosNotifier {
  final AsyncValue<RelatoriosUiState> _initial;
  final Completer<RelatoriosUiState>? loadingCompleter;
  bool recarregarChamado = false;
  DateTime? mesSelecionadoChamado;

  _MockRelatoriosNotifier(this._initial, {this.loadingCompleter});

  @override
  Future<RelatoriosUiState> build() async {
    if (_initial is AsyncLoading) {
      return loadingCompleter?.future ?? Completer<RelatoriosUiState>().future;
    }
    if (_initial is AsyncError) {
      throw (_initial as AsyncError).error;
    }
    return _initial.value!;
  }

  @override
  Future<void> recarregar() async {
    recarregarChamado = true;
  }

  @override
  Future<void> selecionarMes(DateTime mes) async {
    mesSelecionadoChamado = mes;
  }
}
