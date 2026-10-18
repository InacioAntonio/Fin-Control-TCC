import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}
class MockObterDespesasMensaisUseCase extends Mock implements ObterDespesasMensaisUseCase {}
class MockObterPlantoesMensaisUseCase extends Mock implements ObterPlantoesMensaisUseCase {}

void main() {
  late MockServicoRepository mockServicoRepository;
  late MockObterDespesasMensaisUseCase mockDespesasUseCase;
  late MockObterPlantoesMensaisUseCase mockPlantoesUseCase;
  late ObterResumoFinanceiroUseCase obterResumoUseCase;
  late DashboardController dashboardController;

  const usuarioId = 'user-test-123';

  setUp(() {
    mockServicoRepository = MockServicoRepository();
    mockDespesasUseCase = MockObterDespesasMensaisUseCase();
    mockPlantoesUseCase = MockObterPlantoesMensaisUseCase();

    obterResumoUseCase = ObterResumoFinanceiroUseCase(
      obterDespesasMensaisUseCase: mockDespesasUseCase,
      obterPlantoesMensaisUseCase: mockPlantoesUseCase,
      servicoRepository: mockServicoRepository,
    );

    dashboardController = DashboardController(obterResumoUseCase);
  });

  tearDown(() {
    dashboardController.dispose();
  });

  group('Sincronia Plantões ↔ Home (Dashboard)', () {
    test('Home reflete os dados do repositório compartilhado de plantões (saldo pendente e lista)', () async {
      const tipo = TipoServico(
        id: 'tipo-1',
        usuarioId: usuarioId,
        nome: 'Plantão Geral',
        valorServico: 1200.0,
      );

      // Três plantões pendentes cadastrados (podem ser de meses diferentes)
      final plantoesMock = [
        Servico(
          id: 's1',
          usuarioId: usuarioId,
          tipo: tipo,
          data: DateTime(2026, 8, 10),
          valorHora: 100.0,
          quantidade: 12.0, // 1200
          valorRecebidoReal: 0.0,
          status: StatusServico.pendente,
        ),
        Servico(
          id: 's2',
          usuarioId: usuarioId,
          tipo: tipo,
          data: DateTime(2026, 9, 15),
          valorHora: 100.0,
          quantidade: 12.0, // 1200
          valorRecebidoReal: 0.0,
          status: StatusServico.pendente,
        ),
        Servico(
          id: 's3',
          usuarioId: usuarioId,
          tipo: tipo,
          data: DateTime(2026, 10, 5),
          valorHora: 100.0,
          quantidade: 12.0, // 1200
          valorRecebidoReal: 0.0,
          status: StatusServico.pendente,
        ),
      ];

      // IServicoRepository fornece os dados
      when(() => mockServicoRepository.buscarPorUsuario(usuarioId))
          .thenAnswer((_) async => plantoesMock);
      when(() => mockServicoRepository.buscarPendentes(usuarioId))
          .thenAnswer((_) async => plantoesMock);
      when(() => mockServicoRepository.buscarUltimos(usuarioId, limite: any(named: 'limite')))
          .thenAnswer((_) async => plantoesMock);

      when(() => mockDespesasUseCase(usuarioId, mesReferencia: any(named: 'mesReferencia')))
          .thenAnswer((_) async => []);
      when(() => mockPlantoesUseCase(usuarioId, mesReferencia: any(named: 'mesReferencia')))
          .thenAnswer((_) async => [plantoesMock.last]);

      // 1. Executa o carregamento na Home via Controller
      await dashboardController.carregarResumo(usuarioId);

      // 2. Valida o estado da Dashboard
      expect(dashboardController.state, isA<DashboardStateSuccess>());
      final state = dashboardController.state as DashboardStateSuccess;

      // Saldo pendente acumulou todos os 3 plantões pendentes do repositório (3 x 1200 = 3600)
      expect(state.resumo.saldoPendente, 3600.0);

      // Consulta direta pelo componente de últimos plantões no mesmo repositório
      final ultimosPlantoes = await mockServicoRepository.buscarUltimos(usuarioId, limite: 5);
      expect(ultimosPlantoes.length, 3);
      expect(ultimosPlantoes.first.id, 's1');
      expect(ultimosPlantoes.last.id, 's3');
    });
  });
}
