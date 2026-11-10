import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/confirmar_recebimento_usecase.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}

void main() {
  late ConfirmarRecebimentoUseCase useCase;
  late MockServicoRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(StatusServico.pendente);
  });

  setUp(() {
    mockRepository = MockServicoRepository();
    useCase = ConfirmarRecebimentoUseCase(
      mockRepository,
      const CalcularStatusRecebimentoUseCase(),
    );
  });

  final servico = Servico(
    id: 'servico-1',
    usuarioId: 'user-1',
    tipo: const TipoServico(
      id: 'tipo-1',
      usuarioId: 'user-1',
      nome: 'Plantão Diurno',
      valorServico: 100.0,
    ),
    data: DateTime(2024, 10, 14),
    valorHora: 100.0,
    quantidade: 12,
    valorRecebidoReal: 0,
    status: StatusServico.pendente,
  );

  void mockAtualizarRecebimento() {
    when(
      () => mockRepository.atualizarRecebimento(
        servicoId: any(named: 'servicoId'),
        valorRecebidoReal: any(named: 'valorRecebidoReal'),
        glosa: any(named: 'glosa'),
        novoStatus: any(named: 'novoStatus'),
        observacoes: any(named: 'observacoes'),
      ),
    ).thenAnswer((_) async {});
  }

  group('ConfirmarRecebimentoUseCase', () {
    test('deve retornar PAGO e persistir quando valor correto', () async {
      mockAtualizarRecebimento();

      final resultado = await useCase(
        servico: servico,
        valorRecebido: 1200.0,
        glosa: 0,
      );

      expect(resultado, StatusServico.pago);
      verify(
        () => mockRepository.atualizarRecebimento(
          servicoId: 'servico-1',
          valorRecebidoReal: 1200.0,
          glosa: 0,
          novoStatus: StatusServico.pago,
          observacoes: null,
        ),
      ).called(1);
    });

    test(
      'deve retornar PAGO_PARCIAL quando valor menor que esperado',
      () async {
        mockAtualizarRecebimento();

        final resultado = await useCase(
          servico: servico,
          valorRecebido: 1000.0,
          glosa: 0,
        );

        expect(resultado, StatusServico.pagoParcial);
      },
    );

    test(
      'deve retornar PAGO_PARCIAL quando há glosa, mesmo com glosa + valor == esperado',
      () async {
        mockAtualizarRecebimento();

        // valorLiquidoPrevisto=1200, glosa=200, valorRecebido=1000 → perda de 200 → PAGO_PARCIAL
        final resultado = await useCase(
          servico: servico,
          valorRecebido: 1000.0,
          glosa: 200.0,
        );

        expect(resultado, StatusServico.pagoParcial);
      },
    );

    test('deve propagar erro do repository', () async {
      when(
        () => mockRepository.atualizarRecebimento(
          servicoId: any(named: 'servicoId'),
          valorRecebidoReal: any(named: 'valorRecebidoReal'),
          glosa: any(named: 'glosa'),
          novoStatus: any(named: 'novoStatus'),
          observacoes: any(named: 'observacoes'),
        ),
      ).thenThrow(Exception('Erro de rede'));

      expect(
        () => useCase(servico: servico, valorRecebido: 1200.0, glosa: 0),
        throwsA(isA<Exception>()),
      );
    });
  });
}
