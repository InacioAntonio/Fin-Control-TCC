import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_por_tipo_usecase.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}

void main() {
  late BuscarPendentesPorTipoUseCase useCase;
  late MockServicoRepository mockRepository;

  setUp(() {
    mockRepository = MockServicoRepository();
    useCase = BuscarPendentesPorTipoUseCase(mockRepository);
  });

  const tipoServico = TipoServico(
    id: 'tipo-1',
    usuarioId: 'user-1',
    nome: 'Hospital Albert Einstein',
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

  group('BuscarPendentesPorTipoUseCase', () {
    test(
      'deve chamar repository.buscarPendentesPorTipo com parâmetros corretos',
      () async {
        when(
          () => mockRepository.buscarPendentesPorTipo('user-1', 'tipo-1'),
        ).thenAnswer((_) async => [servicoPendente]);

        final resultado = await useCase('user-1', 'tipo-1');

        expect(resultado.length, 1);
        expect(resultado.first.id, 'servico-1');
        verify(
          () => mockRepository.buscarPendentesPorTipo('user-1', 'tipo-1'),
        ).called(1);
      },
    );

    test(
      'deve retornar lista vazia quando nao ha plantões pendentes do tipo',
      () async {
        when(
          () => mockRepository.buscarPendentesPorTipo('user-1', 'tipo-1'),
        ).thenAnswer((_) async => []);

        final resultado = await useCase('user-1', 'tipo-1');

        expect(resultado, isEmpty);
      },
    );

    test('deve propagar erro do repository', () async {
      when(
        () => mockRepository.buscarPendentesPorTipo(any(), any()),
      ).thenThrow(Exception('Erro de rede'));

      expect(() => useCase('user-1', 'tipo-1'), throwsA(isA<Exception>()));
    });
  });
}
