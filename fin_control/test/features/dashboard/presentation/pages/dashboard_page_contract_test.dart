import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/acoes_rapidas_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/ultimos_plantoes_section.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';

class MockDashboardController extends Mock implements DashboardController {}
class MockGetUsuarioAtualUseCase extends Mock implements GetUsuarioAtualUseCase {}
class MockSignOutUseCase extends Mock implements SignOutUseCase {}
class MockServicoRepository extends Mock implements IServicoRepository {}
class MockRegistrarPlantaoUseCase extends Mock implements RegistrarPlantaoUseCase {}
class MockGetTiposServicoUseCase extends Mock implements GetTiposServicoUseCase {}

void main() {
  late MockDashboardController mockDashboardController;
  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;
  late MockSignOutUseCase mockSignOut;
  late MockServicoRepository mockServicoRepository;
  late MockRegistrarPlantaoUseCase mockRegistrarPlantao;
  late MockGetTiposServicoUseCase mockGetTiposServico;

  const testUsuario = Usuario(
    id: 'user-contract-1',
    email: 'medico@test.com',
    nome: 'Dr. Roberto',
  );

  setUp(() {
    mockDashboardController = MockDashboardController();
    mockGetUsuarioAtual = MockGetUsuarioAtualUseCase();
    mockSignOut = MockSignOutUseCase();
    mockServicoRepository = MockServicoRepository();
    mockRegistrarPlantao = MockRegistrarPlantaoUseCase();
    mockGetTiposServico = MockGetTiposServicoUseCase();

    getIt.reset();
    getIt.registerSingleton<DashboardController>(mockDashboardController);
    getIt.registerSingleton<GetUsuarioAtualUseCase>(mockGetUsuarioAtual);
    getIt.registerSingleton<SignOutUseCase>(mockSignOut);
    getIt.registerSingleton<IServicoRepository>(mockServicoRepository);
    getIt.registerSingleton<RegistrarPlantaoUseCase>(mockRegistrarPlantao);
    getIt.registerSingleton<GetTiposServicoUseCase>(mockGetTiposServico);

    when(() => mockGetUsuarioAtual()).thenAnswer((_) async => testUsuario);
    when(() => mockDashboardController.addUniqueListener(any())).thenReturn(null);
    when(() => mockDashboardController.removeUniqueListener(any())).thenReturn(null);
    when(() => mockDashboardController.dadosPertencem(any())).thenReturn(true);
    when(() => mockServicoRepository.buscarUltimos(any(), limite: any(named: 'limite')))
        .thenAnswer((_) async => []);
  });

  tearDown(() {
    getIt.reset();
  });

  Widget createWidgetUnderTest() {
    return const MaterialApp(
      home: DashboardPage(),
    );
  }

  group('DashboardPage Contract & Visual Persistence', () {
    testWidgets(
      'Mesmo em DashboardStateEmpty, exibe ResumoCards, AcoesRapidas (+ Registrar Plantão) e UltimosPlantoes',
      (tester) async {
        when(() => mockDashboardController.state).thenReturn(const DashboardStateEmpty());

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        // 1. Contrato dos Cards de Resumo presente
        expect(find.byType(ResumoCardsSection), findsOneWidget);

        // 2. Contrato das Ações Rápidas (botão de registrar novo plantão) presente
        expect(find.byType(AcoesRapidasSection), findsOneWidget);
        expect(find.text('Registrar\nNovo Plantão'), findsOneWidget);

        // 3. Contrato da Seção de Últimos Plantões presente
        expect(find.byType(UltimosPlantoesSection), findsOneWidget);
        expect(find.text('ÚLTIMOS PLANTÕES'), findsOneWidget);
      },
    );
  });
}
