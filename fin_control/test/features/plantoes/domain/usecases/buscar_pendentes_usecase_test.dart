import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_usecase.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}

void main() {
  late BuscarPendentesUseCase useCase;
  late MockServicoRepository mockRepository;

  setUp(() {
    mockRepository = MockServicoRepository();
    useCase = BuscarPendentesUseCase(mockRepository);
  });

  const tipoServico = TipoServico(
    id: 'tipo-1',
    usuarioId: 'user-1',
    nome: 'Plantão Diurno',
    valorServico: 100.0,
  );

  final servicoPendente = Servico(
    id: 'servico-1',
    usuarioId: 'user-1',
    tipo: tipoServico,
    data: DateTime(2024, 10, 14),
    valorHora: 100.0,
    quantidade: 12,
    valorRecebidoReal: 0,
    status: StatusServico.pendente,
  );

  group('BuscarPendentesUseCase', () {
    test('deve retornar o resultado do repositorio diretamente', () async {
      when(
        () => mockRepository.buscarPendentes('user-1'),
      ).thenAnswer((_) async => [servicoPendente]);

      final resultado = await useCase('user-1');

      expect(resultado.length, 1);
      expect(resultado.first.id, 'servico-1');
      expect(resultado.first.status, StatusServico.pendente);
    });

    test(
      'deve retornar lista vazia quando repositorio nao retorna pendentes',
      () async {
        when(
          () => mockRepository.buscarPendentes('user-1'),
        ).thenAnswer((_) async => []);

        final resultado = await useCase('user-1');

        expect(resultado, isEmpty);
      },
    );

    test(
      'deve chamar repository.buscarPendentes com usuarioId correto',
      () async {
        when(
          () => mockRepository.buscarPendentes('user-1'),
        ).thenAnswer((_) async => []);

        await useCase('user-1');

        verify(() => mockRepository.buscarPendentes('user-1')).called(1);
      },
    );
  });
}
