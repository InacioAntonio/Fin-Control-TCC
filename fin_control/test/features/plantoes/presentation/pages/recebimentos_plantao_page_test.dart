import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:fin_control/features/plantoes/presentation/pages/recebimentos_plantao_page.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_item.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

class MockListar extends Mock implements ListarRecebimentosDoPlantaoUseCase {}

class MockExcluir extends Mock implements ExcluirRecebimentoUseCase {}

/// `testWidgets` com tela alta: o ListView só constrói o que cabe na tela.
void tw(String descricao, Future<void> Function(WidgetTester) corpo) {
  testWidgets(descricao, (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await corpo(tester);
  });
}

void main() {
  late MockListar listar;
  late MockExcluir excluir;

  const tipo = TipoServico(
    id: 't1',
    usuarioId: 'u1',
    nome: 'UTI',
    local: 'Hospital X',
    valorServico: 0,
  );

  Servico plantao({StatusServico status = StatusServico.pendente}) => Servico(
    id: 's1',
    usuarioId: 'u1',
    tipo: tipo,
    data: DateTime(2026, 11, 9),
    valorHora: 900,
    quantidade: 1,
    valorRecebidoReal: 0,
    status: status,
  );

  Recebimento lanc(String id, double valor) => Recebimento(
    id: id,
    servicoId: 's1',
    valorRecebido: valor,
    dataPagamento: DateTime(2026, 11, 20),
    competencia: DateTime(2026, 11),
  );

  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
    registerFallbackValue(lanc('x', 1));
  });

  setUp(() async {
    listar = MockListar();
    excluir = MockExcluir();
    await getIt.reset();
    getIt.registerSingleton<ListarRecebimentosDoPlantaoUseCase>(listar);
    getIt.registerSingleton<ExcluirRecebimentoUseCase>(excluir);
  });

  tearDown(() async => getIt.reset());

  Widget app(Servico s) => ProviderScope(
    retry: semRetryAutomatico,
    child: MaterialApp(home: RecebimentosPlantaoPage(servico: s)),
  );

  group('RecebimentosPlantaoPage - Contrato dos 4 Estados', () {
    tw('1. Loading: indicador com a app bar visível', (tester) async {
      final completer = Completer<List<Recebimento>>();
      when(() => listar('s1')).thenAnswer((_) => completer.future);

      await tester.pumpWidget(app(plantao()));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(ClinicalAppBar), findsOneWidget);
      expect(find.text('Recebimentos'), findsOneWidget);

      completer.complete([]);
      await tester.pumpAndSettle();
    });

    tw('2. Data: resumo soma os pagamentos e lista cada um', (tester) async {
      when(
        () => listar('s1'),
      ).thenAnswer((_) async => [lanc('a', 500), lanc('b', 400)]);

      await tester.pumpWidget(app(plantao()));
      await tester.pumpAndSettle();

      expect(find.byType(RecebimentoItem), findsNWidgets(2));
      expect(find.text('Recebido'), findsOneWidget);
      expect(find.textContaining('900,00'), findsWidgets);
      expect(find.text('PAGO'), findsOneWidget);
      expect(find.byType(ClinicalEmptyState), findsNothing);
    });

    tw('3. Empty: só a lista vira estado vazio; resumo e CTA ficam', (
      tester,
    ) async {
      when(() => listar('s1')).thenAnswer((_) async => []);

      await tester.pumpWidget(app(plantao()));
      await tester.pumpAndSettle();

      expect(find.byType(ClinicalEmptyState), findsOneWidget);
      expect(find.text('Nenhum pagamento registrado.'), findsOneWidget);
      expect(find.text('Em aberto'), findsOneWidget);
      expect(find.text('PENDENTE'), findsOneWidget);
      final botao = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(botao.onPressed, isNotNull);
      expect(find.text('Novo recebimento'), findsOneWidget);
    });

    tw('4. Error: mensagem e "Tentar novamente" recupera', (tester) async {
      when(
        () => listar('s1'),
      ).thenAnswer((_) => Future.error(Exception('falha de rede')));

      await tester.pumpWidget(app(plantao()));
      await tester.pumpAndSettle();

      expect(find.text('Tentar novamente'), findsOneWidget);
      expect(find.byType(ClinicalAppBar), findsOneWidget);

      when(() => listar('s1')).thenAnswer((_) async => [lanc('a', 900)]);
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();

      expect(find.byType(RecebimentoItem), findsOneWidget);
    });
  });

  tw('glosa contestada deixa o plantão DIVERGENTE e em aberto', (tester) async {
    when(() => listar('s1')).thenAnswer(
      (_) async => [
        Recebimento(
          id: 'a',
          servicoId: 's1',
          valorRecebido: 800,
          valorGlosa: 100,
          situacaoGlosa: SituacaoGlosa.contestada,
          motivoGlosa: 'hora extra não paga',
          dataPagamento: DateTime(2026, 11, 20),
          competencia: DateTime(2026, 11),
        ),
      ],
    );

    await tester.pumpWidget(app(plantao()));
    await tester.pumpAndSettle();

    expect(find.text('DIVERGENTE'), findsOneWidget);
    expect(find.text('Glosa contestada'), findsOneWidget);
    expect(find.textContaining('hora extra não paga'), findsOneWidget);
  });

  tw('excluir pede confirmação e só então chama o caso de uso', (tester) async {
    when(() => listar('s1')).thenAnswer((_) async => [lanc('a', 900)]);
    when(() => excluir('a')).thenAnswer((_) async {});

    await tester.pumpWidget(app(plantao()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Excluir pagamento'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir pagamento?'), findsOneWidget);
    verifyNever(() => excluir(any()));

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    verifyNever(() => excluir(any()));

    await tester.tap(find.byTooltip('Excluir pagamento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    verify(() => excluir('a')).called(1);
  });

  tw('plantão cancelado não permite novo pagamento', (tester) async {
    when(() => listar('s1')).thenAnswer((_) async => []);

    await tester.pumpWidget(app(plantao(status: StatusServico.cancelado)));
    await tester.pumpAndSettle();

    final botao = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(botao.onPressed, isNull);
    expect(find.text('Plantão cancelado'), findsWidgets);
  });
}
