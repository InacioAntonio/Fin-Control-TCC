import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/core/services/notification_service.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/buscar_dashboard_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/excluir_meta_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/salvar_meta_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBuscar extends Mock implements BuscarDashboardUseCase {}

class MockSalvar extends Mock implements SalvarMetaUseCase {}

class MockExcluir extends Mock implements ExcluirMetaUseCase {}

class MockUsuario extends Mock implements GetUsuarioAtualUseCase {}

class MockNotificacoes extends Mock implements NotificationService {}

MetaEconomia _meta(String id, String nome, double valor) => MetaEconomia(
  id: id,
  usuarioId: 'u1',
  mes: DateTime.now().month,
  ano: DateTime.now().year,
  valorMeta: valor,
  percentualAlerta: 80,
  nome: nome,
);

/// [economia] é o saldo do mês (recebido − despesas): receitas = economia.
DashboardData _dados({
  required List<MetaEconomia> metas,
  double economia = 0,
}) => DashboardData(
  totalReceitas: economia,
  totalDespesas: 0,
  despesasPorCategoria: const [],
  receitasPorHospital: const [],
  metas: metas,
);

void main() {
  late MockBuscar buscar;
  late MockSalvar salvar;
  late MockExcluir excluir;
  late MockNotificacoes notificacoes;
  late ProviderContainer container;

  setUp(() async {
    buscar = MockBuscar();
    salvar = MockSalvar();
    excluir = MockExcluir();
    notificacoes = MockNotificacoes();
    final usuario = MockUsuario();

    await getIt.reset();
    getIt.registerSingleton<BuscarDashboardUseCase>(buscar);
    getIt.registerSingleton<SalvarMetaUseCase>(salvar);
    getIt.registerSingleton<ExcluirMetaUseCase>(excluir);
    getIt.registerSingleton<GetUsuarioAtualUseCase>(usuario);
    getIt.registerSingleton<NotificationService>(notificacoes);

    when(() => usuario()).thenAnswer(
      (_) async => const Usuario(id: 'u1', email: 'a@a.com', nome: 'A'),
    );
    when(
      () => salvar(
        id: any(named: 'id'),
        usuarioId: any(named: 'usuarioId'),
        mes: any(named: 'mes'),
        ano: any(named: 'ano'),
        valorMeta: any(named: 'valorMeta'),
        percentualAlerta: any(named: 'percentualAlerta'),
        nome: any(named: 'nome'),
      ),
    ).thenAnswer((_) async {});
    when(() => excluir(any())).thenAnswer((_) async {});
    when(
      () => notificacoes.showGoalReachedNotification(any()),
    ).thenAnswer((_) async {});
    when(
      () => notificacoes.showAlertNotification(any(), any()),
    ).thenAnswer((_) async {});

    container = ProviderContainer(retry: semRetryAutomatico);
    addTearDown(container.dispose);
  });

  tearDown(() async => getIt.reset());

  Future<void> carregar() async {
    // Mantém o provider autoDispose vivo durante o teste.
    container.listen(financeiroDashboardProvider, (_, _) {});
    await container.read(financeiroDashboardProvider.future);
  }

  test('salvarMeta sem id cria meta nova no mês exibido', () async {
    when(
      () => buscar('u1', any(), any()),
    ).thenAnswer((_) async => _dados(metas: const []));
    await carregar();

    await container
        .read(financeiroDashboardProvider.notifier)
        .salvarMeta(valorMeta: 3000, percentualAlerta: 80, nome: 'Nova');

    final hoje = DateTime.now();
    verify(
      () => salvar(
        id: null,
        usuarioId: 'u1',
        mes: hoje.month,
        ano: hoje.year,
        valorMeta: 3000,
        percentualAlerta: 80,
        nome: 'Nova',
      ),
    ).called(1);
  });

  test('salvarMeta com id edita a meta e recarrega a lista', () async {
    when(
      () => buscar('u1', any(), any()),
    ).thenAnswer((_) async => _dados(metas: [_meta('m1', 'A', 1000)]));
    await carregar();

    await container
        .read(financeiroDashboardProvider.notifier)
        .salvarMeta(
          id: 'm1',
          valorMeta: 1500,
          percentualAlerta: 90,
          nome: 'A+',
        );

    verify(
      () => salvar(
        id: 'm1',
        usuarioId: 'u1',
        mes: any(named: 'mes'),
        ano: any(named: 'ano'),
        valorMeta: 1500,
        percentualAlerta: 90,
        nome: 'A+',
      ),
    ).called(1);
    verify(() => buscar('u1', any(), any())).called(2); // carga + recarga
  });

  test('excluirMeta chama o use case com o id e recarrega', () async {
    when(
      () => buscar('u1', any(), any()),
    ).thenAnswer((_) async => _dados(metas: [_meta('m1', 'A', 1000)]));
    await carregar();

    await container
        .read(financeiroDashboardProvider.notifier)
        .excluirMeta('m1');

    verify(() => excluir('m1')).called(1);
    verify(() => buscar('u1', any(), any())).called(2);
  });

  test('metaDeleteProvider expõe o erro quando a exclusão falha', () async {
    when(
      () => buscar('u1', any(), any()),
    ).thenAnswer((_) async => _dados(metas: [_meta('m1', 'A', 1000)]));
    await carregar();
    when(() => excluir(any())).thenThrow(Exception('falhou'));

    await container.read(metaDeleteProvider.notifier).excluir('m1');

    expect(container.read(metaDeleteProvider).hasError, isTrue);
  });

  test(
    'notifica cada meta atingida uma única vez, sem repetir ao recarregar',
    () async {
      final metas = [_meta('m1', 'Pequena', 1000), _meta('m2', 'Média', 2000)];
      when(
        () => buscar('u1', any(), any()),
      ).thenAnswer((_) async => _dados(metas: metas, economia: 2500));

      await carregar();
      await container.read(financeiroDashboardProvider.notifier).recarregar();

      verify(
        () => notificacoes.showGoalReachedNotification('Pequena'),
      ).called(1);
      verify(() => notificacoes.showGoalReachedNotification('Média')).called(1);
    },
  );

  test(
    'gastar muito NÃO atinge meta de economia (usa o saldo, não as despesas)',
    () async {
      when(() => buscar('u1', any(), any())).thenAnswer(
        (_) async => DashboardData(
          totalReceitas: 0,
          totalDespesas: 5000, // saldo = -5000
          despesasPorCategoria: const [],
          receitasPorHospital: const [],
          metas: [_meta('m1', 'Reserva', 1000)],
        ),
      );

      await carregar();

      verifyNever(() => notificacoes.showGoalReachedNotification(any()));
      verifyNever(() => notificacoes.showAlertNotification(any(), any()));
    },
  );

  test('alerta e meta atingida são avaliados por meta, não pelo mês', () async {
    final metas = [_meta('m1', 'Perto', 1000), _meta('m2', 'Longe', 9000)];
    // Economia de 850: 85% de "Perto" (alerta) e longe do alerta de "Longe".
    when(
      () => buscar('u1', any(), any()),
    ).thenAnswer((_) async => _dados(metas: metas, economia: 850));

    await carregar();

    verify(() => notificacoes.showAlertNotification('Perto', 80)).called(1);
    verifyNever(() => notificacoes.showAlertNotification('Longe', any()));
    verifyNever(() => notificacoes.showGoalReachedNotification(any()));
  });
}
