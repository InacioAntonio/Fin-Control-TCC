import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';
import 'package:fin_control/features/despesas/domain/usecases/criar_despesa_usecase.dart';

class MockIDespesaRepository extends Mock implements IDespesaRepository {}

class FakeDespesa extends Fake implements Despesa {}

void main() {
  late CriarDespesaUseCase useCase;
  late MockIDespesaRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(FakeDespesa());
  });

  setUp(() {
    mockRepository = MockIDespesaRepository();
    useCase = CriarDespesaUseCase(mockRepository);
  });

  test('deve criar despesa no repositório', () async {
    const categoria = CategoriaDespesa(
      id: 'cat-1',
      usuarioId: 'user-1',
      nome: 'Alimentação',
    );

    final despesa = Despesa(
      id: 'desp-1',
      usuarioId: 'user-1',
      categoria: categoria,
      descricao: 'Almoço restaurante',
      valor: 45.90,
      data: DateTime.now(),
    );

    when(() => mockRepository.registrar(any())).thenAnswer((_) async {});

    await useCase(despesa);

    verify(() => mockRepository.registrar(despesa)).called(1);
  });
}
