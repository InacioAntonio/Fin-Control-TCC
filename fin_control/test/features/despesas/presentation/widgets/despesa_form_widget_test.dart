import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_form_widget.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

class FakeDespesasMesNotifier extends DespesasMesNotifier {
  @override
  Future<DespesasMesState> build() async {
    return DespesasMesState.fromDespesas(
      mesReferencia: DateTime(2026, 10, 1),
      despesas: const [],
    );
  }
}

class FakeCategoriasDespesaNotifier extends CategoriasDespesaNotifier {
  final List<CategoriaDespesa> initial;
  FakeCategoriasDespesaNotifier(this.initial);

  @override
  Future<List<CategoriaDespesa>> build() async => initial;
}

void main() {
  const mockCategorias = [
    CategoriaDespesa(id: 'cat-1', usuarioId: 'u1', nome: 'Transporte'),
    CategoriaDespesa(id: 'cat-2', usuarioId: 'u1', nome: 'Alimentação'),
  ];

  Widget buildWidget({List<CategoriaDespesa>? categorias}) {
    return ProviderScope(
      overrides: [
        despesasMesProvider.overrideWith(FakeDespesasMesNotifier.new),
        categoriasDespesaProvider.overrideWith(
          () => FakeCategoriasDespesaNotifier(categorias ?? mockCategorias),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DespesaFormWidget(
              onSave: () {},
              categorias: categorias ?? mockCategorias,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('valida campos com Zod e exibe mensagens de erro nos inputs', (tester) async {
    await tester.pumpWidget(buildWidget());
    await tester.pumpAndSettle();

    // Rola até o botão e clica em Adicionar sem preencher nada
    print('Categorias no widget: ${categorias.length}');
    final buttonFinder = find.widgetWithText(ElevatedButton, 'Adicionar');
    print('Button found: ${buttonFinder.evaluate().length}');
    await tester.ensureVisible(buttonFinder);
    await tester.tap(buttonFinder);
    await tester.pump();

    // Mensagens definidas no schema Zod da despesa
    expect(find.text('Informe a descrição da despesa'), findsWidgets);
    expect(find.text('Informe um valor válido e maior que zero'), findsWidgets);

    // Ao digitar na descrição, o erro dela deve ser limpo imediatamente
    final descField = find.widgetWithText(ClinicalTextField, 'Ex: Uber para o hospital');
    await tester.enterText(descField, 'Combustível');
    await tester.pump();

    expect(find.text('Informe a descrição da despesa'), findsNothing);
    // Mas o erro de valor ainda permanece
    expect(find.text('Informe um valor válido e maior que zero'), findsWidgets);
  });
}
