import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';

class MockTipoServicoRepository extends Mock implements TipoServicoRepository {}

void main() {
  late MockTipoServicoRepository mockRepository;
  late GetTiposServicoUseCase getUseCase;
  late CreateTipoServicoUseCase createUseCase;
  late DeleteTipoServicoUseCase deleteUseCase;

  setUp(() {
    mockRepository = MockTipoServicoRepository();
    getUseCase = GetTiposServicoUseCase(mockRepository);
    createUseCase = CreateTipoServicoUseCase(mockRepository);
    deleteUseCase = DeleteTipoServicoUseCase(mockRepository);
  });

  const tServico = TipoServico(
    id: '1',
    usuarioId: 'u1',
    nome: 'Plantão',
    valorServico: 100.0,
  );

  group('Tipos Servico UseCases', () {
    test('GetTiposServicoUseCase deve chamar repository', () async {
      when(
        () => mockRepository.getTiposServico('u1'),
      ).thenAnswer((_) async => [tServico]);

      final result = await getUseCase('u1');

      expect(result, [tServico]);
      verify(() => mockRepository.getTiposServico('u1')).called(1);
    });

    test('CreateTipoServicoUseCase deve chamar repository', () async {
      when(
        () => mockRepository.createTipoServico(tServico),
      ).thenAnswer((_) async => tServico);

      await createUseCase(tServico);

      verify(() => mockRepository.createTipoServico(tServico)).called(1);
    });

    test('DeleteTipoServicoUseCase deve chamar repository', () async {
      when(
        () => mockRepository.deleteTipoServico('1'),
      ).thenAnswer((_) async {});

      await deleteUseCase('1');

      verify(() => mockRepository.deleteTipoServico('1')).called(1);
    });
  });
}
