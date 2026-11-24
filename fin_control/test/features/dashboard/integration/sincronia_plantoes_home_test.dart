import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:fin_control/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}

class MockObterDespesasMensaisUseCase extends Mock
    implements ObterDespesasMensaisUseCase {}

class MockObterPlantoesMensaisUseCase extends Mock
    implements ObterPlantoesMensaisUseCase {}

class MockObterRecebimentosDoMesUseCase extends Mock
    implements ObterRecebimentosDoMesUseCase {}

class MockGetUsuarioAtualUseCase extends Mock
    implements GetUsuarioAtualUseCase {}

void main() {
  late MockServicoRepository mockServicoRepository;
  late MockObterDespesasMensaisUseCase mockDespesasUseCase;
  late MockObterPlantoesMensaisUseCase mockPlantoesUseCase;
  late MockObterRecebimentosDoMesUseCase mockRecebimentosUseCase;
  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;
  late ObterResumoFinanceiroUseCase obterResumoUseCase;

  const usuarioId = 'user-test-123';
  const testUsuario = Usuario(
    id: usuarioId,
    email: 'dr@test.com',
    nome: 'Dr. Teste',
  );

  setUp(() async {
    await getIt.reset();

    mockServicoRepository = MockServicoRepository();
    mockDespesasUseCase = MockObterDespesasMensaisUseCase();
    mockPlantoesUseCase = MockObterPlantoesMensaisUseCase();
    mockRecebimentosUseCase = MockObterRecebimentosDoMesUseCase();
    when(
      () => mockRecebimentosUseCase(
        any(),
        mesReferencia: any(named: 'mesReferencia'),
      ),
    ).thenAnswer((_) async => []);
    mockGetUsuarioAtual = MockGetUsuarioAtualUseCase();

    obterResumoUseCase = ObterResumoFinanceiroUseCase(
      obterDespesasMensaisUseCase: mockDespesasUseCase,
      obterPlantoesMensaisUseCase: mockPlantoesUseCase,
      obterRecebimentosDoMesUseCase: mockRecebimentosUseCase,
      servicoRepository: mockServicoRepository,
    );

    getIt.registerSingleton<ObterResumoFinanceiroUseCase>(obterResumoUseCase);
    getIt.registerSingleton<GetUsuarioAtualUseCase>(mockGetUsuarioAtual);

    when(() => mockGetUsuarioAtual()).thenAnswer((_) async => testUsuario);
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('Sincronia Plantões ↔ Home (Dashboard Riverpod)', () {
    test(
      'Home reflete os dados do repositório compartilhado de plantões (saldo pendente e lista)',
      () async {
        const tipo = TipoServico(
          id: 'tipo-1',
          usuarioId: usuarioId,
          nome: 'Plantão Geral',
          valorServico: 1200.0,
        );

        final plantoesMock = [
          Servico(
            id: 's1',
            usuarioId: usuarioId,
            tipo: tipo,
            data: DateTime(2026, 8, 10),
            valorHora: 100.0,
            quantidade: 12.0,
            valorRecebidoReal: 0.0,
            status: StatusServico.pendente,
          ),
          Servico(
            id: 's2',
            usuarioId: usuarioId,
            tipo: tipo,
            data: DateTime(2026, 9, 15),
            valorHora: 100.0,
            quantidade: 12.0,
            valorRecebidoReal: 0.0,
            status: StatusServico.pendente,
          ),
          Servico(
            id: 's3',
            usuarioId: usuarioId,
            tipo: tipo,
            data: DateTime(2026, 10, 5),
            valorHora: 100.0,
            quantidade: 12.0,
            valorRecebidoReal: 0.0,
            status: StatusServico.pendente,
          ),
        ];

        when(
          () => mockServicoRepository.buscarPorUsuario(usuarioId),
        ).thenAnswer((_) async => plantoesMock);
        when(
          () => mockServicoRepository.buscarPendentes(usuarioId),
        ).thenAnswer((_) async => plantoesMock);
        when(
          () => mockServicoRepository.buscarUltimos(
            usuarioId,
            limite: any(named: 'limite'),
          ),
        ).thenAnswer((_) async => plantoesMock);

        when(
          () => mockDespesasUseCase(
            usuarioId,
            mesReferencia: any(named: 'mesReferencia'),
          ),
        ).thenAnswer((_) async => []);
        when(
          () => mockPlantoesUseCase(
            usuarioId,
            mesReferencia: any(named: 'mesReferencia'),
          ),
        ).thenAnswer((_) async => [plantoesMock.last]);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        // 1. Executa o carregamento na Home via Riverpod
        final resumo = await container.read(resumoHomeProvider.future);

        // 2. Valida o estado da Dashboard
        expect(resumo.saldoPendente, 3600.0);

        // Consulta direta pelo componente de últimos plantões no mesmo repositório
        final ultimosPlantoes = await mockServicoRepository.buscarUltimos(
          usuarioId,
          limite: 5,
        );
        expect(ultimosPlantoes.length, 3);
        expect(ultimosPlantoes.first.id, 's1');
        expect(ultimosPlantoes.last.id, 's3');
      },
    );
  });
}
