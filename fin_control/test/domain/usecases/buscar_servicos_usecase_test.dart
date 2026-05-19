import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}

void main() {
  late BuscarServicosUseCase usecase;
  late MockServicoRepository mockRepository;

  setUp(() {
    mockRepository = MockServicoRepository();
    usecase = BuscarServicosUseCase(mockRepository);
  });

  test('Deve retornar a lista de serviços do repositorio', () async {
    final servicosMock = [
      Servico(
        id: '1',
        usuarioId: 'user1',
        data: DateTime.now(),
        tipo: const TipoServico(
          id: '1',
          usuarioId: '1',
          nome: 'Plantão Noturno',
          valorServico: 150.0,
        ),
        valorHora: 100,
        quantidade: 10,
        valorRecebidoReal: 0,
        status: StatusServico.pendente,
      ),
    ];

    when(
      () => mockRepository.buscarPorUsuario('user1'),
    ).thenAnswer((_) async => servicosMock);

    final resultado = await usecase.call('user1');

    expect(resultado, servicosMock);
    verify(() => mockRepository.buscarPorUsuario('user1')).called(1);
  });
}
