import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

class MockObterDespesasMensaisUseCase extends Mock
    implements ObterDespesasMensaisUseCase {}

class MockObterPlantoesMensaisUseCase extends Mock
    implements ObterPlantoesMensaisUseCase {}

class MockObterRecebimentosDoMesUseCase extends Mock
    implements ObterRecebimentosDoMesUseCase {}

void main() {
  late ObterResumoFinanceiroUseCase useCase;
  late MockObterDespesasMensaisUseCase mockDespesasUseCase;
  late MockObterPlantoesMensaisUseCase mockPlantoesUseCase;
  late MockObterRecebimentosDoMesUseCase mockRecebimentosUseCase;

  setUp(() {
    mockDespesasUseCase = MockObterDespesasMensaisUseCase();
    mockPlantoesUseCase = MockObterPlantoesMensaisUseCase();
    mockRecebimentosUseCase = MockObterRecebimentosDoMesUseCase();
    when(
      () => mockRecebimentosUseCase(
        any(),
        mesReferencia: any(named: 'mesReferencia'),
      ),
    ).thenAnswer((_) async => []);
    useCase = ObterResumoFinanceiroUseCase(
      obterDespesasMensaisUseCase: mockDespesasUseCase,
      obterPlantoesMensaisUseCase: mockPlantoesUseCase,
      obterRecebimentosDoMesUseCase: mockRecebimentosUseCase,
    );
  });

  group('ObterResumoFinanceiroUseCase', () {
    const usuarioId = 'user-123';
    final mesReferencia = DateTime(2024, 6);

    test(
      'deve retornar resumo vazio quando não há despesas nem plantões',
      () async {
        when(
          () => mockDespesasUseCase(usuarioId, mesReferencia: mesReferencia),
        ).thenAnswer((_) async => []);
        when(
          () => mockPlantoesUseCase(usuarioId, mesReferencia: mesReferencia),
        ).thenAnswer((_) async => []);

        final result = await useCase(usuarioId, mesReferencia: mesReferencia);

        expect(result.saldoMes, 0);
        expect(result.saldoPendente, 0);
        expect(result.totalDespesasMes, 0);
        expect(result.totalPlantoesMes, 0);
        expect(result.quantidadeDespesas, 0);
        expect(result.quantidadePlantoes, 0);
        expect(result.categoriaMaiorDespesa, null);
        expect(result.valorMaiorDespesa, null);
      },
    );

    test('deve calcular total pendente corretamente', () async {
      const categoria = CategoriaDespesa(
        id: 'cat-1',
        usuarioId: usuarioId,
        nome: 'Alimentação',
      );

      final despesas = [
        Despesa(
          id: 'desp-1',
          usuarioId: usuarioId,
          categoria: categoria,
          descricao: 'Almoço',
          valor: 50.0,
          data: DateTime(2024, 6, 15),
        ),
      ];

      const tipoServico = TipoServico(
        id: 'tipo-1',
        usuarioId: usuarioId,
        nome: 'Plantão Normal',
        valorServico: 100.0,
      );

      final plantoes = [
        Servico(
          id: 'serv-1',
          usuarioId: usuarioId,
          tipo: tipoServico,
          data: DateTime(2024, 6, 10),
          valorHora: 100.0,
          quantidade: 2,
          valorRecebidoReal: 0,
          status: StatusServico.pendente,
        ),
      ];

      when(
        () => mockDespesasUseCase(usuarioId, mesReferencia: mesReferencia),
      ).thenAnswer((_) async => despesas);
      when(
        () => mockPlantoesUseCase(usuarioId, mesReferencia: mesReferencia),
      ).thenAnswer((_) async => plantoes);

      final result = await useCase(usuarioId, mesReferencia: mesReferencia);

      expect(result.saldoMes, -50.0); // 0 recebido - 50 despesas
      expect(result.saldoPendente, 200.0); // plantão pendente
      expect(result.totalDespesasMes, 50.0);
      expect(result.totalPlantoesMes, 200.0);
      expect(result.quantidadeDespesas, 1);
      expect(result.quantidadePlantoes, 1);
    });

    test('deve identificar categoria com maior despesa', () async {
      const categoriaAlimentacao = CategoriaDespesa(
        id: 'cat-1',
        usuarioId: usuarioId,
        nome: 'Alimentação',
      );
      const categoriaTransporte = CategoriaDespesa(
        id: 'cat-2',
        usuarioId: usuarioId,
        nome: 'Transporte',
      );

      final despesas = [
        Despesa(
          id: 'desp-1',
          usuarioId: usuarioId,
          categoria: categoriaAlimentacao,
          descricao: 'Almoço',
          valor: 30.0,
          data: DateTime(2024, 6, 15),
        ),
        Despesa(
          id: 'desp-2',
          usuarioId: usuarioId,
          categoria: categoriaTransporte,
          descricao: 'Uber',
          valor: 100.0,
          data: DateTime(2024, 6, 16),
        ),
        Despesa(
          id: 'desp-3',
          usuarioId: usuarioId,
          categoria: categoriaTransporte,
          descricao: 'Ônibus',
          valor: 20.0,
          data: DateTime(2024, 6, 17),
        ),
      ];

      when(
        () => mockDespesasUseCase(usuarioId, mesReferencia: mesReferencia),
      ).thenAnswer((_) async => despesas);
      when(
        () => mockPlantoesUseCase(usuarioId, mesReferencia: mesReferencia),
      ).thenAnswer((_) async => []);

      final result = await useCase(usuarioId, mesReferencia: mesReferencia);

      expect(result.categoriaMaiorDespesa, 'Transporte');
      expect(result.valorMaiorDespesa, 120.0); // 100 + 20
    });
  });
}
