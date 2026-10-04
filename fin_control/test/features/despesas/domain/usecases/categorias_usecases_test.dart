import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/categoria_despesa_repository.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/create_categoria_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/delete_categoria_usecase.dart';

class MockCategoriaRepository extends Mock
    implements CategoriaDespesaRepository {}

void main() {
  late MockCategoriaRepository mockRepository;
  late GetCategoriasUseCase getUseCase;
  late CreateCategoriaUseCase createUseCase;
  late DeleteCategoriaUseCase deleteUseCase;

  setUp(() {
    mockRepository = MockCategoriaRepository();
    getUseCase = GetCategoriasUseCase(mockRepository);
    createUseCase = CreateCategoriaUseCase(mockRepository);
    deleteUseCase = DeleteCategoriaUseCase(mockRepository);
  });

  const tCategoria = CategoriaDespesa(
    id: '1',
    usuarioId: 'u1',
    nome: 'Alimentação',
  );

  group('Categorias UseCases', () {
    test(
      'GetCategoriasUseCase deve chamar repository e retornar lista',
      () async {
        when(
          () => mockRepository.getCategorias('u1'),
        ).thenAnswer((_) async => [tCategoria]);

        final result = await getUseCase('u1');

        expect(result, [tCategoria]);
        verify(() => mockRepository.getCategorias('u1')).called(1);
      },
    );

    test('CreateCategoriaUseCase deve chamar repository', () async {
      when(
        () => mockRepository.createCategoria(tCategoria),
      ).thenAnswer((_) async => tCategoria);

      await createUseCase(tCategoria);

      verify(() => mockRepository.createCategoria(tCategoria)).called(1);
    });

    test('DeleteCategoriaUseCase deve chamar repository', () async {
      when(() => mockRepository.deleteCategoria('1')).thenAnswer((_) async {});

      await deleteUseCase('1');

      verify(() => mockRepository.deleteCategoria('1')).called(1);
    });
  });
}
