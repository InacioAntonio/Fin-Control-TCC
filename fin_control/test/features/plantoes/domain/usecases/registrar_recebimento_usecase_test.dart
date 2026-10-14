import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_recebimento_usecase.dart';

void main() {
  late RegistrarRecebimentoUseCase useCase;
  late CalcularStatusRecebimentoUseCase calcularStatusRecebimentoUseCase;

  setUp(() {
    calcularStatusRecebimentoUseCase = const CalcularStatusRecebimentoUseCase();
    useCase = RegistrarRecebimentoUseCase(calcularStatusRecebimentoUseCase);
  });

  Servico criarServicoPendente({
    double valorHora = 100.0,
    double quantidade = 12.0,
    int percentualDesconto = 0,
  }) {
    return Servico(
      id: 'servico-1',
      usuarioId: 'user-1',
      tipo: const TipoServico(
        id: 'tipo-1',
        usuarioId: 'user-1',
        nome: 'Plantão Diurno',
        valorServico: 100.0,
      ),
      data: DateTime(2024, 10, 14),
      valorHora: valorHora,
      quantidade: quantidade,
      percentualDesconto: percentualDesconto,
      valorRecebidoReal: 0,
      status: StatusServico.pendente,
    );
  }

  group('RegistrarRecebimentoUseCase', () {
    test('deve retornar status PAGO quando valor igual ao esperado', () {
      final servico = criarServicoPendente();
      final resultado = useCase(servico, 1200.0);

      expect(resultado.status, StatusServico.pago);
      expect(resultado.valorRecebidoReal, 1200.0);
    });

    test('deve retornar status PAGO dentro da margem de R\$0.01', () {
      final servico = criarServicoPendente();
      final resultado = useCase(servico, 1200.005);

      expect(resultado.status, StatusServico.pago);
    });

    test(
      'deve retornar status PAGO_PARCIAL quando valor menor que esperado',
      () {
        final servico = criarServicoPendente();
        final resultado = useCase(servico, 1000.0);

        expect(resultado.status, StatusServico.pagoParcial);
        expect(resultado.valorRecebidoReal, 1000.0);
      },
    );

    test(
      'deve retornar status PAGO quando valor maior que esperado (overpayment)',
      () {
        final servico = criarServicoPendente();
        final resultado = useCase(servico, 1500.0);

        expect(resultado.status, StatusServico.pago);
      },
    );

    test('deve considerar percentualDesconto no cálculo', () {
      final servico = criarServicoPendente(percentualDesconto: 10);
      // valorEsperado = (100 * 12) * (1 - 10/100) = 1200 * 0.9 = 1080
      final resultado = useCase(servico, 1080.0);

      expect(resultado.status, StatusServico.pago);
    });

    test('deve preservar campos do servico original', () {
      final servico = criarServicoPendente(percentualDesconto: 5);
      final resultado = useCase(servico, 900.0);

      expect(resultado.id, servico.id);
      expect(resultado.usuarioId, servico.usuarioId);
      expect(resultado.tipo, servico.tipo);
      expect(resultado.data, servico.data);
      expect(resultado.valorHora, servico.valorHora);
      expect(resultado.quantidade, servico.quantidade);
      expect(resultado.percentualDesconto, servico.percentualDesconto);
    });
  });
}
