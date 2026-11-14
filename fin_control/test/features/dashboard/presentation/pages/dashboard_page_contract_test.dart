import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:fin_control/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/loading_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/error_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/acoes_rapidas_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/ultimos_plantoes_section.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_ultimos_plantoes_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';

class MockGetUsuarioAtualUseCase extends Mock
    implements GetUsuarioAtualUseCase {}

class MockSignOutUseCase extends Mock implements SignOutUseCase {}

class MockBuscarUltimos extends Mock implements BuscarUltimosPlantoesUseCase {}

class MockRegistrarPlantaoUseCase extends Mock
    implements RegistrarPlantaoUseCase {}

class MockGetTiposServicoUseCase extends Mock
    implements GetTiposServicoUseCase {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;
  late MockSignOutUseCase mockSignOut;
  late MockBuscarUltimos mockBuscarUltimos;
  late MockRegistrarPlantaoUseCase mockRegistrarPlantao;
  late MockGetTiposServicoUseCase mockGetTiposServico;

  const testUsuario = Usuario(
    id: 'user-contract-1',
    email: 'medico@test.com',
    nome: 'Dr. Roberto',
  );

  setUp(() {
    mockGetUsuarioAtual = MockGetUsuarioAtualUseCase();
    mockSignOut = MockSignOutUseCase();
    mockBuscarUltimos = MockBuscarUltimos();
    mockRegistrarPlantao = MockRegistrarPlantaoUseCase();
    mockGetTiposServico = MockGetTiposServicoUseCase();

    getIt.reset();
    getIt.registerSingleton<GetUsuarioAtualUseCase>(mockGetUsuarioAtual);
    getIt.registerSingleton<SignOutUseCase>(mockSignOut);
    getIt.registerSingleton<BuscarUltimosPlantoesUseCase>(mockBuscarUltimos);
    getIt.registerSingleton<RegistrarPlantaoUseCase>(mockRegistrarPlantao);
    getIt.registerSingleton<GetTiposServicoUseCase>(mockGetTiposServico);

    when(() => mockGetUsuarioAtual()).thenAnswer((_) async => testUsuario);
    when(
      () => mockBuscarUltimos(any(), limite: any(named: 'limite')),
    ).thenAnswer((_) async => []);
    when(() => mockGetTiposServico(any())).thenAnswer((_) async => []);
  });

  tearDown(() {
    getIt.reset();
  });

  Widget createWidgetUnderTest({List<dynamic> overrides = const []}) {
    return ProviderScope(
      retry: semRetryAutomatico,
      overrides: overrides.cast(),
      child: const MaterialApp(home: DashboardPage()),
    );
  }

  group('DashboardPage Contract & Visual Persistence (Riverpod)', () {
    testWidgets('1. Loading: exibe LoadingView durante carregamento do resumo', (
      tester,
    ) async {
      final completer = Completer<ResumoFinanceiroEntity>();

      await tester.pumpWidget(
        createWidgetUnderTest(
          overrides: [
            resumoHomeProvider.overrideWith(
              () => _MockResumoNotifier(
                const AsyncValue.loading(),
                loadingCompleter: completer,
              ),
            ),
          ],
        ),
      );

      expect(find.byType(LoadingView), findsOneWidget);

      // Conclui o completer e drena os timers antes de encerrar o teste de loading
      completer.complete(const ResumoFinanceiroEntity.empty());
      await tester.pump();
    });

    testWidgets('2. Error: exibe ErrorView com mensagem e botão de retry', (
      tester,
    ) async {
      await tester.pumpWidget(
        createWidgetUnderTest(
          overrides: [
            resumoHomeProvider.overrideWith(
              () => _MockResumoNotifier(
                const AsyncValue.error(
                  SocketException('Failed host lookup'),
                  StackTrace.empty,
                ),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(
        find.text(
          'Sem conexão com a internet. Verifique sua rede e tente novamente.',
        ),
        findsOneWidget,
      );
      expect(find.text('Tentar novamente'), findsOneWidget);
    });

    testWidgets(
      '3. Empty: Mesmo com resumo zerado (Empty), exibe ResumoCards, AcoesRapidas (+ Registrar Plantão) e UltimosPlantoes',
      (tester) async {
        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              resumoHomeProvider.overrideWith(
                () => _MockResumoNotifier(
                  const AsyncValue.data(ResumoFinanceiroEntity.empty()),
                ),
              ),
            ],
          ),
        );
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

    testWidgets('4. Data: exibe dados preenchidos nos cards e seções', (
      tester,
    ) async {
      const resumoPreenchido = ResumoFinanceiroEntity(
        saldoMes: 4000.0,
        saldoPendente: 1500.0,
        totalDespesasMes: 1000.0,
        totalPlantoesMes: 5000.0,
        quantidadeDespesas: 2,
        quantidadePlantoes: 3,
        quantidadePendentes: 2,
      );

      await tester.pumpWidget(
        createWidgetUnderTest(
          overrides: [
            resumoHomeProvider.overrideWith(
              () =>
                  _MockResumoNotifier(const AsyncValue.data(resumoPreenchido)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ResumoCardsSection), findsOneWidget);
      expect(find.byType(AcoesRapidasSection), findsOneWidget);
      expect(find.byType(UltimosPlantoesSection), findsOneWidget);

      // docs/RULES.md R1: cards dizem período e significado.
      final nomeMes = DateFormat('MMMM', 'pt_BR').format(DateTime.now());
      expect(find.text('Previsto em $nomeMes'), findsOneWidget);
      expect(find.text('Despesas em $nomeMes'), findsOneWidget);
      expect(find.text('A receber · todos os meses'), findsOneWidget);
      expect(find.textContaining('3 plantões ·'), findsOneWidget);
    });
  });
}

class _MockResumoNotifier extends ResumoHomeNotifier {
  final AsyncValue<ResumoFinanceiroEntity> _initial;
  final Completer<ResumoFinanceiroEntity>? loadingCompleter;
  _MockResumoNotifier(this._initial, {this.loadingCompleter});

  @override
  Future<ResumoFinanceiroEntity> build() async {
    if (_initial is AsyncLoading) {
      return loadingCompleter?.future ??
          Completer<ResumoFinanceiroEntity>().future;
    }
    if (_initial is AsyncError) {
      throw (_initial as AsyncError).error;
    }
    return _initial.value ?? const ResumoFinanceiroEntity.empty();
  }
}
