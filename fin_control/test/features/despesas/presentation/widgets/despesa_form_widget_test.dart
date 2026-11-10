import 'package:fin_control/core/reactive/retry_policy.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_form_widget.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

void main() {
  const categoriaTransporte = CategoriaDespesa(
    id: 'cat-1',
    usuarioId: 'user-1',
    nome: 'Transporte',
  );

  final despesaExistente = Despesa(
    id: 'desp-123',
    usuarioId: 'user-1',
    categoria: categoriaTransporte,
    valor: 45.0,
    data: DateTime(2026, 11, 4),
    descricao: 'Combustível',
  );

  Widget createWidgetUnderTest({
    Despesa? despesa,
    required VoidCallback onSave,
    FutureOr<void> Function()? onDelete,
    List<CategoriaDespesa>? categorias,
    required _MockDespesasMesNotifier despesasNotifier,
  }) {
    return ProviderScope(
      retry: semRetryAutomatico,
      overrides: [
        despesasMesProvider.overrideWith(() => despesasNotifier),
        categoriasDespesaProvider.overrideWith(
          () => _MockCategoriasNotifier(
            const AsyncValue.data([categoriaTransporte]),
          ),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: DespesaFormWidget(
            despesa: despesa,
            onSave: onSave,
            onDelete: onDelete,
            categorias: categorias,
          ),
        ),
      ),
    );
  }

  group('DespesaFormWidget - Submissão e Reatividade', () {
    testWidgets('salva nova despesa com sucesso e dispara onSave', (tester) async {
      bool onSaveDisparado = false;
      final notifier = _MockDespesasMesNotifier();

      await tester.pumpWidget(
        createWidgetUnderTest(
          onSave: () => onSaveDisparado = true,
          despesasNotifier: notifier,
        ),
      );
      await tester.pumpAndSettle();

      // Preenche os campos
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.hintText == 'Ex: Uber para o hospital',
        ),
        'Uber hospital',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.hintText == 'Valor (R\$)',
        ),
        '55,50',
      );
      await tester.pumpAndSettle();

      // Clica em Adicionar
      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();

      expect(notifier.despesaCriada, isNotNull);
      expect(notifier.despesaCriada!.descricao, equals('Uber hospital'));
      expect(notifier.despesaCriada!.valor, equals(55.50));
      expect(notifier.despesaCriada!.categoria.id, equals('cat-1'));
      expect(onSaveDisparado, isTrue);
    });

    testWidgets('exibe mensagem de erro quando notifier falha', (tester) async {
      bool onSaveDisparado = false;
      final notifier = _MockDespesasMesNotifier(deveFalhar: true);

      await tester.pumpWidget(
        createWidgetUnderTest(
          onSave: () => onSaveDisparado = true,
          despesasNotifier: notifier,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.hintText == 'Ex: Uber para o hospital',
        ),
        'Uber hospital',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.hintText == 'Valor (R\$)',
        ),
        '55,50',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Falha ao salvar'), findsOneWidget);
      expect(onSaveDisparado, isFalse);
    });

    testWidgets('exibe botão excluir em modo de edição e executa onDelete ao clicar', (tester) async {
      bool onDeleteDisparado = false;
      final notifier = _MockDespesasMesNotifier();

      await tester.pumpWidget(
        createWidgetUnderTest(
          despesa: despesaExistente,
          onSave: () {},
          onDelete: () {
            onDeleteDisparado = true;
          },
          despesasNotifier: notifier,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FormDeleteButton), findsOneWidget);

      await tester.tap(find.byType(FormDeleteButton));
      await tester.pumpAndSettle();

      expect(onDeleteDisparado, isTrue);
    });

    testWidgets('exibe diálogo de confirmação e chama notifier quando onDelete é nulo', (tester) async {
      final notifier = _MockDespesasMesNotifier();

      await tester.pumpWidget(
        createWidgetUnderTest(
          despesa: despesaExistente,
          onSave: () {},
          onDelete: null,
          despesasNotifier: notifier,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FormDeleteButton), findsOneWidget);

      await tester.tap(find.byType(FormDeleteButton));
      await tester.pumpAndSettle();

      // Confirmação no modal
      expect(find.text('Excluir'), findsWidgets);
      await tester.tap(find.text('Excluir').last);
      await tester.pumpAndSettle();

      expect(notifier.idDeletado, equals('desp-123'));
    });
  });
}

class _MockDespesasMesNotifier extends DespesasMesNotifier {
  final bool deveFalhar;
  Despesa? despesaCriada;
  String? idDeletado;

  _MockDespesasMesNotifier({this.deveFalhar = false});

  @override
  Future<DespesasMesState> build() async {
    return DespesasMesState.fromDespesas(
      mesReferencia: DateTime(2026, 11, 1),
      despesas: [],
    );
  }

  @override
  Future<void> criarDespesa(Despesa despesa) async {
    if (deveFalhar) {
      throw Exception('Falha ao salvar no banco');
    }
    despesaCriada = despesa;
  }

  @override
  Future<void> deletarDespesa(String id) async {
    if (deveFalhar) {
      throw Exception('Falha ao deletar no banco');
    }
    idDeletado = id;
  }
}

class _MockCategoriasNotifier extends CategoriasDespesaNotifier {
  final AsyncValue<List<CategoriaDespesa>> initial;

  _MockCategoriasNotifier(this.initial);

  @override
  Future<List<CategoriaDespesa>> build() async {
    return initial.value ?? [];
  }
}
