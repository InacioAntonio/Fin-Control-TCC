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
import 'package:fin_control/features/plantoes/domain/usecases/buscar_divergencias_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencias_tab.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_item_card.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

class MockBuscarDivergenciasUseCase extends Mock
    implements BuscarDivergenciasUseCase {}

class MockGetUsuarioAtualUseCase extends Mock
    implements GetUsuarioAtualUseCase {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  late MockBuscarDivergenciasUseCase mockBuscarDivergencias;
  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;

  const usuario = Usuario(
    id: 'user-divergencias-123',
    email: 'medico@test.com',
    nome: 'Dr. Lucas',
  );

  const tipo = TipoServico(
    id: 'tipo-1',
    usuarioId: 'user-divergencias-123',
    nome: 'Plantão Emergência',
    local: 'Hospital Central',
    valorServico: 1500.0,
  );

  final divergenciaExemplo = Servico(
    id: 's-div-1',
    usuarioId: 'user-divergencias-123',
    tipo: tipo,
    data: DateTime(2026, 10, 10),
    valorHora: 125.0,
    quantidade: 12.0, // Esperado: 1500
    valorRecebidoReal: 1000.0, // Recebido: 1000 -> Diferença: 500
    status: StatusServico.divergente,
    tipoPlantao: TipoPlantao.diurno,
  );

  setUp(() async {
    await getIt.reset();
    mockBuscarDivergencias = MockBuscarDivergenciasUseCase();
    mockGetUsuarioAtual = MockGetUsuarioAtualUseCase();

    getIt.registerSingleton<GetUsuarioAtualUseCase>(mockGetUsuarioAtual);
    getIt.registerSingleton<BuscarDivergenciasUseCase>(mockBuscarDivergencias);

    when(() => mockGetUsuarioAtual()).thenAnswer((_) async => usuario);
  });

  tearDown(() async {
    await getIt.reset();
  });

  Widget createWidgetUnderTest() {
    return const ProviderScope(
      retry: semRetryAutomatico,
      child: MaterialApp(
        home: Scaffold(
          body: DivergenciasTab(),
        ),
      ),
    );
  }

  group('DivergenciasTab - Anti-Regressão e Máquina de Estados (Riverpod)', () {
    testWidgets(
      'a) Quando o UseCase retorna divergências, o loading desaparece e os cards são renderizados',
      (tester) async {
        when(() => mockBuscarDivergencias(usuario.id))
            .thenAnswer((_) async => [divergenciaExemplo]);

        await tester.pumpWidget(createWidgetUnderTest());

        // Antes da resolução assíncrona, deve estar no loading
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        // Aguarda a resolução do UseCase e transição de estado
        await tester.pumpAndSettle();

        // O loading DEVE desaparecer
        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Os cards de divergência e totalizadores são renderizados
        expect(find.byType(DivergenciaItemCard), findsOneWidget);
        expect(find.text('Plantão Emergência'), findsOneWidget);
        expect(find.text('DIVERGENTE'), findsOneWidget);
      },
    );

    testWidgets(
      'b) Quando o UseCase retorna lista vazia, o loading desaparece e o Empty State é exibido',
      (tester) async {
        when(() => mockBuscarDivergencias(usuario.id))
            .thenAnswer((_) async => []);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        // Loading nunca persiste
        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Empty state clínico exibido
        expect(find.byType(ClinicalEmptyState), findsOneWidget);
        expect(
          find.textContaining('Nenhuma divergência encontrada'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'c) Quando o UseCase lança exceção, o loading encerra e a mensagem de erro com retry é exibida',
      (tester) async {
        when(() => mockBuscarDivergencias(usuario.id))
            .thenThrow(Exception('Falha de rede Supabase'));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        // Loading desaparece
        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Erro com retry exibido
        expect(find.text('Erro ao carregar'), findsOneWidget);
        expect(find.text('Tentar novamente'), findsOneWidget);

        // Ao tentar novamente com sucesso, a view deve se recuperar
        when(() => mockBuscarDivergencias(usuario.id))
            .thenAnswer((_) async => [divergenciaExemplo]);

        await tester.tap(find.text('Tentar novamente'));
        await tester.pumpAndSettle();

        expect(find.byType(DivergenciaItemCard), findsOneWidget);
      },
    );
  });
}
