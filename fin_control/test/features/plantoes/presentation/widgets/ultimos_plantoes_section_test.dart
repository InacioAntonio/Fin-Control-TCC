import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_resumo_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_skeleton_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/ultimos_plantoes_section.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('UltimosPlantoesSection (widget puro) - contrato 4 estados', () {
    testWidgets('1. Loading: exibe skeletons e mantém cabeçalho', (t) async {
      await t.pumpWidget(
        _wrap(
          UltimosPlantoesSection(
            plantoes: const [],
            isLoading: true,
            onRetry: () {},
            onVerTodos: () {},
          ),
        ),
      );
      expect(find.byType(PlantaoSkeletonCard), findsNWidgets(3));
      expect(find.text('ÚLTIMOS PLANTÕES'), findsOneWidget);
    });

    testWidgets('4. Data: renderiza um card por plantão', (t) async {
      const tipo = TipoServico(
        id: 't1',
        usuarioId: 'u1',
        nome: 'Hospital Central',
        valorServico: 100,
      );
      final plantoes = [
        for (var i = 0; i < 2; i++)
          Servico(
            id: 's$i',
            usuarioId: 'u1',
            tipo: tipo,
            data: DateTime(2026, 10, 10 + i),
            valorHora: 100,
            quantidade: 12,
            valorRecebidoReal: 0,
            status: StatusServico.pendente,
          ),
      ];
      await t.pumpWidget(
        _wrap(
          UltimosPlantoesSection(
            plantoes: plantoes,
            onRetry: () {},
            onVerTodos: () {},
          ),
        ),
      );
      expect(find.byType(PlantaoResumoCard), findsNWidgets(2));
      expect(find.byType(ClinicalEmptyState), findsNothing);
    });

    testWidgets(
      '2. Empty: ClinicalEmptyState só na sub-região, cabeçalho intacto',
      (t) async {
        var verTodos = 0;
        await t.pumpWidget(
          _wrap(
            UltimosPlantoesSection(
              plantoes: const [],
              onRetry: () {},
              onVerTodos: () => verTodos++,
            ),
          ),
        );
        expect(find.byType(ClinicalEmptyState), findsOneWidget);
        expect(find.text('Nenhum plantão registrado ainda'), findsOneWidget);
        await t.tap(find.text('Ver todos →'));
        expect(verTodos, 1);
      },
    );

    testWidgets('3. Error: mensagem e botão de retry dispara callback', (
      t,
    ) async {
      var retries = 0;
      await t.pumpWidget(
        _wrap(
          UltimosPlantoesSection(
            plantoes: const [],
            errorMessage: 'Sem conexão',
            onRetry: () => retries++,
            onVerTodos: () {},
          ),
        ),
      );
      expect(find.text('Sem conexão'), findsOneWidget);
      await t.tap(find.text('Tentar novamente'));
      expect(retries, 1);
    });
  });
}
