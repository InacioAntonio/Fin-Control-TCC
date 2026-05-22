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

  final servicoPago = Servico(
    id: 'servico-2',
    usuarioId: 'user-1',
    tipo: tipoServico,
    data: DateTime(2024, 10, 10),
    valorHora: 100.0,
    quantidade: 6,
    valorRecebidoReal: 600.0,
    status: StatusServico.pago,
  );

  group('BuscarPendentesUseCase', () {
    test('deve retornar apenas servicos com status PENDENTE', () async {
      when(() => mockRepository.buscarPorUsuario('user-1'))
          .thenAnswer((_) async => [servicoPendente, servicoPago]);

      final resultado = await useCase('user-1');

      expect(resultado.length, 1);
      expect(resultado.first.id, 'servico-1');
      expect(resultado.first.status, StatusServico.pendente);
    });

    test('deve retornar lista vazia quando nao ha pendentes', () async {
      when(() => mockRepository.buscarPorUsuario('user-1'))
          .thenAnswer((_) async => [servicoPago]);

      final resultado = await useCase('user-1');

      expect(resultado, isEmpty);
    });

    test('deve chamar repository.buscarPorUsuario com usuarioId correto', () async {
      when(() => mockRepository.buscarPorUsuario('user-1'))
          .thenAnswer((_) async => []);

      await useCase('user-1');

      verify(() => mockRepository.buscarPorUsuario('user-1')).called(1);
    });
  });
}
