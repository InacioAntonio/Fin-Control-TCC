import 'dart:io';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/services/notification_service.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/buscar_dashboard_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/salvar_meta_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/pages/financeiro_dashboard_page.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/financeiro_error_view.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/financeiro_loading_view.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/graficos_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/meta_economia_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/saldo_mes_section.dart';

class MockBuscarDashboardUseCase extends Mock
    implements BuscarDashboardUseCase {}

class MockSalvarMetaUseCase extends Mock implements SalvarMetaUseCase {}

class MockGetUsuarioAtualUseCase extends Mock
    implements GetUsuarioAtualUseCase {}

class MockNotificationService extends Mock implements NotificationService {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  late MockBuscarDashboardUseCase mockBuscarDashboard;
  late MockSalvarMetaUseCase mockSalvarMeta;
  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;
  late MockNotificationService mockNotificationService;

  const testUsuario = Usuario(
    id: 'user-financeiro-1',
    email: 'medico@test.com',
    nome: 'Dr. Roberto',
  );

  setUp(() {
    mockBuscarDashboard = MockBuscarDashboardUseCase();
    mockSalvarMeta = MockSalvarMetaUseCase();
    mockGetUsuarioAtual = MockGetUsuarioAtualUseCase();
    mockNotificationService = MockNotificationService();

    getIt.reset();
    getIt.registerSingleton<BuscarDashboardUseCase>(mockBuscarDashboard);
    getIt.registerSingleton<SalvarMetaUseCase>(mockSalvarMeta);
    getIt.registerSingleton<GetUsuarioAtualUseCase>(mockGetUsuarioAtual);
    getIt.registerSingleton<NotificationService>(mockNotificationService);

    when(() => mockGetUsuarioAtual()).thenAnswer((_) async => testUsuario);
  });

  tearDown(() {
    getIt.reset();
  });

  Widget createWidgetUnderTest({List<dynamic> overrides = const []}) {
    return ProviderScope(
      retry: semRetryAutomatico,
      overrides: overrides.cast(),
      child: const MaterialApp(home: FinanceiroDashboardPage()),
    );
  }

  group('FinanceiroDashboardPage - Contratos e Persistência Visual', () {
    testWidgets(
      '1. Loading: exibe FinanceiroLoadingView enquanto carrega dados',
      (tester) async {
        final completer = Completer<FinanceiroDashboardUiState>();
        addTearDown(() {
          if (!completer.isCompleted) completer.completeError('done');
        });

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              financeiroDashboardProvider.overrideWith(
                () => _MockFinanceiroNotifier(
                  const AsyncValue.loading(),
                  loadingCompleter: completer,
                ),
              ),
            ],
          ),
        );

        expect(find.byType(FinanceiroLoadingView), findsOneWidget);
      },
    );

    testWidgets(
      '2. Error: exibe FinanceiroErrorView com mensagem e botão de retry',
      (tester) async {
        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              financeiroDashboardProvider.overrideWith(
                () => _MockFinanceiroNotifier(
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

        expect(find.byType(FinanceiroErrorView), findsOneWidget);
        expect(
          find.text(
            'Sem conexão com a internet. Verifique sua rede e tente novamente.',
          ),
          findsOneWidget,
        );
        expect(find.text('Tentar novamente'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Contrato de Mês Zerado: em mês sem receitas nem despesas (receitas == 0 e despesas == 0), o Card de Saldo, o seletor de meses (< MÊS ANO >) e a Meta de Economia CONTINUAM VISÍVEIS na tela',
      (tester) async {
        final mesAtual = DateTime(2026, 10, 1);
        final nomeMesEsperado = DateFormat(
          'MMMM yyyy',
          'pt_BR',
        ).format(mesAtual);

        const dataZerada = DashboardData(
          totalReceitas: 0.0,
          totalDespesas: 0.0,
          despesasPorCategoria: [],
          receitasPorHospital: [],
          metas: [
            MetaEconomia(
              id: 'm1',
              usuarioId: 'u1',
              mes: 10,
              ano: 2026,
              valorMeta: 3000.0,
              percentualAlerta: 80,
              nome: 'Meta Reserva',
            ),
          ],
        );

        final uiStateZerado = FinanceiroDashboardUiState(
          data: dataZerada,
          mesAtual: mesAtual,
        );

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              financeiroDashboardProvider.overrideWith(
                () => _MockFinanceiroNotifier(AsyncValue.data(uiStateZerado)),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // 1. O Card principal de Saldo está presente
        expect(find.byType(SaldoMesSection), findsOneWidget);

        // 2. O seletor de mês (< MÊS ANO >) está presente dentro do SaldoMesSection
        expect(find.byIcon(Icons.chevron_left), findsOneWidget);
        expect(find.text(nomeMesEsperado.toUpperCase()), findsOneWidget);

        // 3. Os valores de saldo zerado aparecem
        expect(find.text('Saldo'), findsOneWidget);

        // 4. A seção de Meta de Economia CONTINUA visível
        expect(find.byType(MetaEconomiaSection), findsOneWidget);
        expect(find.text('Meta Reserva'), findsOneWidget);

        // 5. O Empty State dos gráficos é exibido localmente
        expect(find.text('Nenhuma movimentação neste mês'), findsOneWidget);
        expect(
          find.text(
            'Registre plantões ou despesas para ver o resumo dos gráficos.',
          ),
          findsOneWidget,
        );

        // 6. GraficosSection completa (com tabs) NÃO é exibida quando zerada
        expect(find.byType(GraficosSection), findsNothing);
      },
    );

    testWidgets(
      '4. Contrato de Mês Preenchido: exibe SaldoMesSection, GraficosSection e MetaEconomiaSection',
      (tester) async {
        final mesAtual = DateTime(2026, 10, 1);
        const dataPreenchida = DashboardData(
          totalReceitas: 8000.0,
          totalDespesas: 3500.0,
          despesasPorCategoria: [
            CategoriaValor(
              nome: 'Alimentação',
              valor: 1500.0,
              corHex: 0xFF1E88E5,
            ),
          ],
          receitasPorHospital: [
            CategoriaValor(
              nome: 'Hospital Regional',
              valor: 8000.0,
              corHex: 0xFF43A047,
            ),
          ],
        );

        final uiStatePreenchido = FinanceiroDashboardUiState(
          data: dataPreenchida,
          mesAtual: mesAtual,
        );

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              financeiroDashboardProvider.overrideWith(
                () =>
                    _MockFinanceiroNotifier(AsyncValue.data(uiStatePreenchido)),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SaldoMesSection), findsOneWidget);
        expect(find.byType(GraficosSection), findsOneWidget);
        expect(find.byType(MetaEconomiaSection), findsOneWidget);
        expect(find.text('Nenhuma movimentação neste mês'), findsNothing);
      },
    );

    testWidgets(
      '5. Navegação de mês anterior: ao tocar em chevron_left invoca irParaMesAnterior',
      (tester) async {
        final mesAtual = DateTime(2026, 10, 1);
        const dataZerada = DashboardData(
          totalReceitas: 0.0,
          totalDespesas: 0.0,
          despesasPorCategoria: [],
          receitasPorHospital: [],
        );

        final uiStateZerado = FinanceiroDashboardUiState(
          data: dataZerada,
          mesAtual: mesAtual,
        );

        final notifier = _MockFinanceiroNotifier(
          AsyncValue.data(uiStateZerado),
        );

        await tester.pumpWidget(
          createWidgetUnderTest(
            overrides: [
              financeiroDashboardProvider.overrideWith(() => notifier),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.chevron_left), findsOneWidget);
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pump();

        expect(notifier.mesAnteriorChamado, isTrue);
      },
    );
  });
}

class _MockFinanceiroNotifier extends FinanceiroDashboardNotifier {
  final AsyncValue<FinanceiroDashboardUiState> _initial;
  final Completer<FinanceiroDashboardUiState>? loadingCompleter;
  bool mesAnteriorChamado = false;

  _MockFinanceiroNotifier(this._initial, {this.loadingCompleter});

  @override
  Future<FinanceiroDashboardUiState> build() async {
    if (_initial is AsyncLoading) {
      return loadingCompleter?.future ??
          Completer<FinanceiroDashboardUiState>().future;
    }
    if (_initial is AsyncError) {
      throw (_initial as AsyncError).error;
    }
    return _initial.value!;
  }

  @override
  Future<void> irParaMesAnterior() async {
    mesAnteriorChamado = true;
  }
}
