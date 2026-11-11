import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/plantoes/domain/entities/resultado_registro_plantao.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';

class MockRegistrarPlantaoUseCase extends Mock
    implements RegistrarPlantaoUseCase {}

void main() {
  const tipo = TipoServico(
    id: 't1',
    usuarioId: 'u1',
    nome: 'UTI',
    valorServico: 0,
  );
  late MockRegistrarPlantaoUseCase useCase;
  late ProviderContainer container;
  late int reconstrucoes;

  setUpAll(() {
    registerFallbackValue(tipo);
    registerFallbackValue(DateTime(2026));
  });

  setUp(() async {
    useCase = MockRegistrarPlantaoUseCase();
    await getIt.reset();
    getIt.registerSingleton<RegistrarPlantaoUseCase>(useCase);

    reconstrucoes = 0;
    container = ProviderContainer(retry: semRetryAutomatico);
    addTearDown(container.dispose);
    container.listen(registrarPlantaoProvider, (_, _) {});
    // Provider financeiro dependente: invalidar provoca nova construção, e o
    // listener dispara (o carregamento falha sem GetIt, e isso não importa).
    container.listen(
      plantoesPendentesProvider(null),
      (_, _) => reconstrucoes++,
    );
  });

  tearDown(() async => getIt.reset());

  void stub(ResultadoRegistroPlantao r) => when(
    () => useCase(
      tipoServico: any(named: 'tipoServico'),
      data: any(named: 'data'),
      quantidade: any(named: 'quantidade'),
      valorHora: any(named: 'valorHora'),
      tipoPlantao: any(named: 'tipoPlantao'),
      origemPlantao: any(named: 'origemPlantao'),
      percentualDesconto: any(named: 'percentualDesconto'),
      observacoes: any(named: 'observacoes'),
      confirmarSemelhante: any(named: 'confirmarSemelhante'),
    ),
  ).thenAnswer((_) async => r);

  Future<void> registrar() async {
    await container
        .read(registrarPlantaoProvider.notifier)
        .registrar(
          tipoServico: tipo,
          data: DateTime(2026, 11, 12),
          quantidade: 12,
          valorHora: 100,
        );
    await Future<void>.delayed(Duration.zero);
  }

  test('semelhante: guarda o resultado e NÃO invalida nada', () async {
    stub(const PlantaoSemelhanteEncontrado([]));
    await Future<void>.delayed(Duration.zero);
    final antes = reconstrucoes;

    await registrar();

    expect(
      container.read(registrarPlantaoProvider).value,
      isA<PlantaoSemelhanteEncontrado>(),
    );
    expect(reconstrucoes, antes);
  });

  test('registrado: invalida os providers financeiros', () async {
    stub(const PlantaoRegistrado());
    await Future<void>.delayed(Duration.zero);
    final antes = reconstrucoes;

    await registrar();

    expect(
      container.read(registrarPlantaoProvider).value,
      isA<PlantaoRegistrado>(),
    );
    expect(reconstrucoes, greaterThan(antes));
  });
}
