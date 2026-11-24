import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipos_servico_tab.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/service_card.dart';

class MockGetTiposServicoUseCase extends Mock
    implements GetTiposServicoUseCase {}

class MockDeleteTipoServicoUseCase extends Mock
    implements DeleteTipoServicoUseCase {}

class MockGetUsuarioAtualUseCase extends Mock
    implements GetUsuarioAtualUseCase {}

void main() {
  late MockGetTiposServicoUseCase mockGetTiposServico;
  late MockDeleteTipoServicoUseCase mockDeleteTipoServico;
  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;

  const testUsuario = Usuario(
    id: 'user-tipos-1',
    email: 'medico@test.com',
    nome: 'Dr. Plantonista',
  );

  const testTipo = TipoServico(
    id: 'tipo-1',
    usuarioId: 'user-tipos-1',
    nome: 'Plantão UTI Adulto',
    local: 'Hospital Regional',
    valorServico: 1500.0,
  );

  setUp(() {
    mockGetTiposServico = MockGetTiposServicoUseCase();
    mockDeleteTipoServico = MockDeleteTipoServicoUseCase();
    mockGetUsuarioAtual = MockGetUsuarioAtualUseCase();

    getIt.reset();
    getIt.registerSingleton<GetUsuarioAtualUseCase>(mockGetUsuarioAtual);
    getIt.registerSingleton<GetTiposServicoUseCase>(mockGetTiposServico);
    getIt.registerSingleton<DeleteTipoServicoUseCase>(mockDeleteTipoServico);

    when(() => mockGetUsuarioAtual()).thenAnswer((_) async => testUsuario);
  });

  tearDown(() {
    getIt.reset();
  });

  Widget createWidgetUnderTest() {
    return const ProviderScope(
      retry: semRetryAutomatico,
      child: MaterialApp(
        home: Scaffold(
          body: TiposServicoTab(enableNavigationToPendentes: false),
        ),
      ),
    );
  }

  group('TiposServicoTab - Contrato dos 4 Estados (Riverpod)', () {
    testWidgets(
      '1. Loading: exibe CircularProgressIndicator durante carregamento',
      (tester) async {
        when(
          () => mockGetTiposServico(testUsuario.id),
        ).thenAnswer((_) async => [testTipo]);

        await tester.pumpWidget(createWidgetUnderTest());

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(ServiceCard), findsOneWidget);
      },
    );

    testWidgets(
      '2. Data: renderiza lista de ServiceCard e FloatingActionButton',
      (tester) async {
        when(
          () => mockGetTiposServico(testUsuario.id),
        ).thenAnswer((_) async => [testTipo]);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(ServiceCard), findsOneWidget);
        expect(find.text('Plantão UTI Adulto'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
      },
    );

    testWidgets('3. Empty: exibe mensagem quando lista vazia', (tester) async {
      when(
        () => mockGetTiposServico(testUsuario.id),
      ).thenAnswer((_) async => []);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Nenhum serviço encontrado.'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('4. Error: exibe mensagem de erro com retry e recupera', (
      tester,
    ) async {
      when(
        () => mockGetTiposServico(testUsuario.id),
      ).thenAnswer((_) => Future.error(Exception('Falha de conexão')));

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Erro ao carregar serviços'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);

      when(
        () => mockGetTiposServico(testUsuario.id),
      ).thenAnswer((_) async => [testTipo]);

      await tester.tap(find.text('Tentar novamente'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Erro ao carregar serviços'), findsNothing);
      expect(find.byType(ServiceCard), findsOneWidget);
    });
  });
}
