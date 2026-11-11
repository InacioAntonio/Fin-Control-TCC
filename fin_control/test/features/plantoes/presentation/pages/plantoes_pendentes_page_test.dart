import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_por_tipo_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/pages/plantoes_pendentes_page.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_list_item.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_empty_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_error_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantoes_totalizador_card.dart';

class MockBuscarServicosUseCase extends Mock implements BuscarServicosUseCase {}

class MockBuscarPendentesPorTipoUseCase extends Mock
    implements BuscarPendentesPorTipoUseCase {}

class MockGetUsuarioAtualUseCase extends Mock
    implements GetUsuarioAtualUseCase {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });
  late MockBuscarServicosUseCase mockBuscarServicos;
  late MockBuscarPendentesPorTipoUseCase mockBuscarPendentesPorTipo;
  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;

  const testUsuario = Usuario(
    id: 'user-plantao-1',
    email: 'medico@test.com',
    nome: 'Dr. Plantonista',
  );

  const testTipo = TipoServico(
    id: 'tipo-1',
    usuarioId: 'user-plantao-1',
    nome: 'Plantão Geral',
    local: 'Hospital Municipal',
    valorServico: 1200.0,
  );

  final testServico = Servico(
    id: 'servico-1',
    usuarioId: 'user-plantao-1',
    tipo: testTipo,
    data: DateTime(2026, 10, 1),
    valorHora: 100.0,
    quantidade: 12.0,
    valorRecebidoReal: 0,
    status: StatusServico.pendente,
    tipoPlantao: TipoPlantao.diurno,
    origemPlantao: OrigemPlantao.fixo,
  );

  setUp(() {
    mockBuscarServicos = MockBuscarServicosUseCase();
    mockBuscarPendentesPorTipo = MockBuscarPendentesPorTipoUseCase();
    mockGetUsuarioAtual = MockGetUsuarioAtualUseCase();

    getIt.reset();
    getIt.registerSingleton<GetUsuarioAtualUseCase>(mockGetUsuarioAtual);
    getIt.registerSingleton<BuscarServicosUseCase>(mockBuscarServicos);
    getIt.registerSingleton<BuscarPendentesPorTipoUseCase>(
      mockBuscarPendentesPorTipo,
    );

    when(() => mockGetUsuarioAtual()).thenAnswer((_) async => testUsuario);
  });

  tearDown(() {
    getIt.reset();
  });

  Widget createWidgetUnderTest({TipoServico? tipoServico}) {
    return ProviderScope(
      retry: semRetryAutomatico,
      child: MaterialApp(home: PlantoesPendentesPage(tipoServico: tipoServico)),
    );
  }

  group('PlantoesPendentesPage - Contrato dos 4 Estados (Riverpod)', () {
    testWidgets(
      '1. Loading: exibe CircularProgressIndicator enquanto carrega',
      (tester) async {
        when(
          () => mockBuscarServicos(testUsuario.id),
        ).thenAnswer((_) async => [testServico]);

        await tester.pumpWidget(createWidgetUnderTest());

        // Antes do pumpAndSettle resolver o Future, está em loading
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(PlantaoListItem), findsOneWidget);
      },
    );

    testWidgets('2. Data: renderiza itens e totalizador com sucesso', (
      tester,
    ) async {
      when(
        () => mockBuscarServicos(testUsuario.id),
      ).thenAnswer((_) async => [testServico]);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(PlantaoListItem), findsOneWidget);
      expect(find.text('Plantão Geral'), findsOneWidget);
      expect(find.text('Histórico de Plantões'), findsOneWidget);
    });

    testWidgets(
      '3. Empty: exibe PendentesEmptySection quando não há plantões',
      (tester) async {
        when(
          () => mockBuscarServicos(testUsuario.id),
        ).thenAnswer((_) async => []);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(PendentesEmptySection), findsOneWidget);
        expect(
          find.textContaining('Nenhum plantão encontrado'),
          findsOneWidget,
        );
        // LEI 4: busca, chips e card continuam visíveis.
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('TODOS'), findsOneWidget);
        expect(find.byType(PlantoesTotalizadorCard), findsOneWidget);
        expect(find.text('A receber · todos os meses'), findsOneWidget);
      },
    );

    testWidgets(
      '4. Error: exibe PendentesErrorSection e permite retry com sucesso',
      (tester) async {
        when(() => mockBuscarServicos(testUsuario.id)).thenAnswer(
          (_) => Future.error(Exception('Erro de conexão com o banco')),
        );

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(PendentesErrorSection), findsOneWidget);
        expect(find.text('Erro ao carregar plantões'), findsOneWidget);
        expect(find.text('Tentar novamente'), findsOneWidget);

        // Ao clicar em tentar novamente com resposta de sucesso
        when(
          () => mockBuscarServicos(testUsuario.id),
        ).thenAnswer((_) async => [testServico]);

        await tester.tap(find.text('Tentar novamente'));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(PendentesErrorSection), findsNothing);
        expect(find.byType(PlantaoListItem), findsOneWidget);
      },
    );

    testWidgets(
      '5. Totalizador "a receber" ignora plantões já pagos (espelha o dashboard)',
      (tester) async {
        final pago = Servico(
          id: 'servico-pago',
          usuarioId: 'user-plantao-1',
          tipo: testTipo,
          data: DateTime(2026, 10, 2),
          valorHora: 100.0,
          quantidade: 12.0,
          valorRecebidoReal: 1200,
          status: StatusServico.pago,
        );
        when(
          () => mockBuscarServicos(testUsuario.id),
        ).thenAnswer((_) async => [testServico, pago]);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.byType(PlantaoListItem), findsNWidgets(2));
        // Só o pendente (R$ 1.200,00) entra; o pago (R$ 1.200,00) não.
        expect(find.textContaining('1.200,00'), findsWidgets);
        expect(find.textContaining('2.400,00'), findsNothing);
      },
    );

    testWidgets('6. Chip PAGO: card vira "Recebido" e soma o valor recebido', (
      tester,
    ) async {
      final pago = Servico(
        id: 'servico-pago',
        usuarioId: 'user-plantao-1',
        tipo: testTipo,
        data: DateTime(2026, 10, 2),
        valorHora: 100.0,
        quantidade: 12.0,
        valorRecebidoReal: 840,
        status: StatusServico.pago,
      );
      when(
        () => mockBuscarServicos(testUsuario.id),
      ).thenAnswer((_) async => [testServico, pago]);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();
      expect(find.text('A receber · todos os meses'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'PAGO'));
      await tester.pumpAndSettle();

      expect(find.text('Recebido · todos os meses'), findsOneWidget);
      expect(find.text('A receber · todos os meses'), findsNothing);
      expect(find.textContaining('840,00'), findsOneWidget);
      expect(find.text('1 plantão recebido'), findsOneWidget);
    });

    testWidgets(
      '7. Agrupa pela competência e mostra a etiqueta quando difere da data',
      (tester) async {
        final competenciaNov = Servico(
          id: 'servico-comp',
          usuarioId: 'user-plantao-1',
          tipo: testTipo,
          data: DateTime(2026, 10, 28),
          mesCompetencia: DateTime(2026, 11),
          valorHora: 7.0,
          quantidade: 12.0,
          valorRecebidoReal: 0,
          status: StatusServico.pendente,
        );
        when(
          () => mockBuscarServicos(testUsuario.id),
        ).thenAnswer((_) async => [testServico, competenciaNov]);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.text('NOVEMBRO 2026'), findsOneWidget);
        expect(find.text('OUTUBRO 2026'), findsOneWidget);
        expect(find.text('competência nov/2026'), findsOneWidget);
      },
    );
  });
}
