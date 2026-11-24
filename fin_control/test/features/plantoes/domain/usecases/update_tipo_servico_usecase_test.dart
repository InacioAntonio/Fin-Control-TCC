import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';

class MockTipoServicoRepository extends Mock implements TipoServicoRepository {}

void main() {
  late MockTipoServicoRepository mockRepository;
  late UpdateTipoServicoUseCase useCase;

  setUp(() {
    mockRepository = MockTipoServicoRepository();
    useCase = UpdateTipoServicoUseCase(mockRepository);
  });

  const tServico = TipoServico(
    id: '1',
    usuarioId: 'u1',
    nome: 'Plantão Atualizado',
    local: 'Hospital Central',
    valorServico: 200.0,
    valorDesconto: 5.0,
  );

  test(
    'deve chamar repository.updateTipoServico com os dados corretos',
    () async {
      when(
        () => mockRepository.updateTipoServico(tServico),
      ).thenAnswer((_) async => tServico);

      final result = await useCase(tServico);

      expect(result, tServico);
      verify(() => mockRepository.updateTipoServico(tServico)).called(1);
    },
  );
}
