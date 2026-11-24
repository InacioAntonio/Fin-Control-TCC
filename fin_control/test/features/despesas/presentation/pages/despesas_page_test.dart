import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/presentation/pages/despesas_page.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_expense_card.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_sections.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_summary_card.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  const categoriaPadrao = CategoriaDespesa(
    id: 'cat-1',
    usuarioId: 'user-1',
    nome: 'Transporte',
  );

  final despesaExemplo = Despesa(
    id: 'desp-1',
    usuarioId: 'user-1',
    categoria: categoriaPadrao,
    descricao: 'Uber para hospital',
    valor: 45.50,
    data: DateTime(2026, 10, 15, 14, 30),
  );

  Widget createWidgetUnderTest({List<dynamic> overrides = const []}) {
    return ProviderScope(
      retry: semRetryAutomatico,
      overrides: overrides.cast(),
      child: const MaterialApp(home: DespesasPage()),
    );
  }

  group('DespesasPage - Contrato dos 4 Estados (LEI 4 e LEI 5)', () {
    testWidgets(
      '1. Loading: exibe indicador de progresso e ClinicalAppBar sem travar',
      (tester) async {
        final completer = Completer<DespesasMesState>();

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              despesasMesProvider.overrideWith(
                () => _MockDespesasMesNotifier(
                  const AsyncValue.loading(),
                  loadingCompleter: completer,
                ),
              ),
              categoriasDespesaProvider.overrideWith(
                () => _MockCategoriasNotifier(const AsyncValue.data([])),
              ),
            ],
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(find.text('Gestão de Despesas'), findsOneWidget);

        completer.complete(
          DespesasMesState.fromDespesas(
            mesReferencia: DateTime(2026, 10, 1),
            despesas: [],
          ),
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('2. Error: exibe mensagem de erro e botão de retry operante', (
      tester,
    ) async {
      final notifier = _MockDespesasMesNotifier(
        const AsyncValue.error(
          PostgrestException(
            message: 'relation "despesa" does not exist',
            code: '42P01',
          ),
          StackTrace.empty,
        ),
      );

      await tester.pumpWidget(
        createWidgetUnderTest(
          overrides: [
            despesasMesProvider.overrideWith(() => notifier),
            categoriasDespesaProvider.overrideWith(
              () => _MockCategoriasNotifier(const AsyncValue.data([])),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ClinicalAppBar), findsOneWidget);
      expect(
        find.text(
          'Não foi possível concluir a operação no servidor. Tente novamente.',
        ),
        findsOneWidget,
      );
      expect(find.text('Tentar novamente'), findsOneWidget);

      await tester.tap(find.text('Tentar novamente'));
      await tester.pump();
      expect(notifier.recarregarChamado, isTrue);
    });

    testWidgets(
      '3. Data: renderiza lista de despesas, cards de resumo e seletor',
      (tester) async {
        final state = DespesasMesState.fromDespesas(
          mesReferencia: DateTime(2026, 10, 1),
          despesas: [despesaExemplo],
        );

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              despesasMesProvider.overrideWith(
                () => _MockDespesasMesNotifier(AsyncValue.data(state)),
              ),
              categoriasDespesaProvider.overrideWith(
                () => _MockCategoriasNotifier(
                  const AsyncValue.data([categoriaPadrao]),
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(find.byType(DespesaPeriodoSelector), findsOneWidget);
        expect(find.byType(DespesaSummaryCard), findsOneWidget);
        expect(find.text('45,50'), findsOneWidget);
        expect(find.byType(DespesaExpenseCard), findsOneWidget);
        expect(find.text('Uber para hospital'), findsOneWidget);
        expect(find.byType(ClinicalEmptyState), findsNothing);
      },
    );

    testWidgets(
      '4. Empty (LEI 4): quando não houver despesas, AppBar, seletor de mês, card de resumo e CTA permanecem visíveis e operantes, com ClinicalEmptyState apenas na lista',
      (tester) async {
        final emptyState = DespesasMesState.fromDespesas(
          mesReferencia: DateTime(2026, 10, 1),
          despesas: [],
        );

        final notifier = _MockDespesasMesNotifier(AsyncValue.data(emptyState));

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              despesasMesProvider.overrideWith(() => notifier),
              categoriasDespesaProvider.overrideWith(
                () => _MockCategoriasNotifier(
                  const AsyncValue.data([categoriaPadrao]),
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // 1. ClinicalAppBar permanece intacto
        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(find.text('Gestão de Despesas'), findsOneWidget);

        // 2. Seletor de Competência < MÊS ANO > permanece visível e operante
        expect(find.byType(DespesaPeriodoSelector), findsOneWidget);
        expect(find.text('OUTUBRO 2026'), findsOneWidget);
        expect(find.byIcon(Icons.chevron_left), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right), findsOneWidget);

        // 3. Card de Resumo permanece visível com valor zerado
        expect(find.byType(DespesaSummaryCard), findsOneWidget);
        // NumberFormat pt_BR usa espaço não separável depois de "R$".
        expect(find.textContaining('0,00'), findsAtLeastNWidgets(1));

        // 4. CTA / FloatingActionButton permanece visível e clicável
        expect(find.byType(FloatingActionButton), findsOneWidget);

        // 5. ClinicalEmptyState substitui APENAS a sub-região da lista
        expect(find.byType(ClinicalEmptyState), findsOneWidget);
        expect(
          find.text('Nenhuma despesa encontrada para este período.'),
          findsOneWidget,
        );

        // Testa navegação de competência no estado vazio
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pump();
        expect(notifier.mesSelecionadoChamado, isNotNull);
        expect(notifier.mesSelecionadoChamado!.month, equals(9));
      },
    );
  });
}

class _MockDespesasMesNotifier extends DespesasMesNotifier {
  final AsyncValue<DespesasMesState> _initial;
  final Completer<DespesasMesState>? loadingCompleter;
  bool recarregarChamado = false;
  DateTime? mesSelecionadoChamado;

  _MockDespesasMesNotifier(this._initial, {this.loadingCompleter});

  @override
  Future<DespesasMesState> build() async {
    if (_initial is AsyncLoading) {
      return loadingCompleter?.future ?? Completer<DespesasMesState>().future;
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
  Future<void> selecionarMes(DateTime novoMes) async {
    mesSelecionadoChamado = novoMes;
  }
}

class _MockCategoriasNotifier extends CategoriasDespesaNotifier {
  final AsyncValue<List<CategoriaDespesa>> _initial;

  _MockCategoriasNotifier(this._initial);

  @override
  Future<List<CategoriaDespesa>> build() async {
    if (_initial.hasError) {
      throw _initial.error!;
    }
    return _initial.value ?? [];
  }
}
