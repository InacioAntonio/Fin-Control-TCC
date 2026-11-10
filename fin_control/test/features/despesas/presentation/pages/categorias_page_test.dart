import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/presentation/pages/categorias_page.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/despesas/presentation/widgets/categoria_item_card.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

void main() {
  final categoriasMock = [
    const CategoriaDespesa(
      id: 'cat-1',
      usuarioId: 'user-1',
      nome: 'Alimentação',
    ),
    const CategoriaDespesa(
      id: 'cat-2',
      usuarioId: 'user-1',
      nome: 'Transporte',
    ),
  ];

  Widget createWidgetUnderTest({List<dynamic> overrides = const []}) {
    return ProviderScope(
      retry: semRetryAutomatico,
      overrides: overrides.cast(),
      child: const MaterialApp(home: CategoriasPage()),
    );
  }

  group('CategoriasPage - Contrato dos 4 Estados (Riverpod)', () {
    testWidgets(
      '1. Loading: exibe indicador de carregamento e ClinicalAppBar',
      (tester) async {
        final completer = Completer<List<CategoriaDespesa>>();

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              categoriasDespesaProvider.overrideWith(
                () => _MockCategoriasNotifier(
                  const AsyncValue.loading(),
                  completer: completer,
                ),
              ),
            ],
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(find.text('Categorias'), findsOneWidget);

        completer.complete([]);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets(
      '2. Error: exibe mensagem e botão retry que recarrega os dados',
      (tester) async {
        final notifier = _MockCategoriasNotifier(
          const AsyncValue.error(
            PostgrestException(
              message: 'permission denied for table categoria',
              code: '42501',
            ),
            StackTrace.empty,
          ),
        );

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [categoriasDespesaProvider.overrideWith(() => notifier)],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(
          find.text('Você não tem permissão para realizar esta ação.'),
          findsOneWidget,
        );
        expect(find.text('Tentar novamente'), findsOneWidget);

        await tester.tap(find.text('Tentar novamente'));
        await tester.pump();
        expect(notifier.recarregarChamado, isTrue);
      },
    );

    testWidgets('3. Data: renderiza itens de categoria via CategoriaItemCard', (
      tester,
    ) async {
      await tester.pumpWidget(
        createWidgetUnderTest(
          overrides: [
            categoriasDespesaProvider.overrideWith(
              () => _MockCategoriasNotifier(AsyncValue.data(categoriasMock)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ClinicalAppBar), findsOneWidget);
      expect(find.byType(CategoriaItemCard), findsNWidgets(2));
      expect(find.text('Alimentação'), findsOneWidget);
      expect(find.text('Transporte'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byType(ClinicalEmptyState), findsNothing);
    });

    testWidgets(
      '4. Empty: exibe ClinicalEmptyState quando a lista estiver vazia',
      (tester) async {
        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              categoriasDespesaProvider.overrideWith(
                () => _MockCategoriasNotifier(const AsyncValue.data([])),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ClinicalAppBar), findsOneWidget);
        expect(find.byType(ClinicalEmptyState), findsOneWidget);
        expect(find.text('Nenhuma categoria encontrada.'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
      },
    );
  });
}

class _MockCategoriasNotifier extends CategoriasDespesaNotifier {
  final AsyncValue<List<CategoriaDespesa>> _initial;
  final Completer<List<CategoriaDespesa>>? completer;
  bool recarregarChamado = false;

  _MockCategoriasNotifier(this._initial, {this.completer});

  @override
  Future<List<CategoriaDespesa>> build() async {
    if (_initial is AsyncLoading) {
      return completer?.future ?? Completer<List<CategoriaDespesa>>().future;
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
}
