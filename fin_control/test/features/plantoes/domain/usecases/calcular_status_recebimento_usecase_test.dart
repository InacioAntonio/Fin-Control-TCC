import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';

void main() {
  late CalcularStatusRecebimentoUseCase useCase;

  setUp(() => useCase = const CalcularStatusRecebimentoUseCase());

  Servico _criarServico({
    double valorHora = 100,
    double quantidade = 12,
    int desconto = 0,
  }) {
    return Servico(
      id: 's1',
      usuarioId: 'u1',
      tipo: const TipoServico(
        id: 't1',
        usuarioId: 'u1',
        nome: 'UTI',
        valorServico: 100,
      ),
      data: DateTime(2024, 10, 14),
      valorHora: valorHora,
      quantidade: quantidade,
      percentualDesconto: desconto,
      valorRecebidoReal: 0,
      status: StatusServico.pendente,
    );
  }

  group('CalcularStatusRecebimentoUseCase', () {
    test('retorna PAGO quando valor == esperado', () {
      final s = _criarServico();
      expect(
        useCase(servico: s, valorRecebido: 1200, glosa: 0),
        StatusServico.pago,
      );
    });

    test('retorna PAGO dentro da margem de R\$0.01', () {
      final s = _criarServico();
      expect(
        useCase(servico: s, valorRecebido: 1200.005, glosa: 0),
        StatusServico.pago,
      );
    });

    test('retorna PAGO_PARCIAL quando pagou menos sem glosa', () {
      final s = _criarServico();
      expect(
        useCase(servico: s, valorRecebido: 1000, glosa: 0),
        StatusServico.pagoParcial,
      );
    });

    test('retorna PAGO quando glosa + valor == esperado', () {
      final s = _criarServico();
      expect(
        useCase(servico: s, valorRecebido: 1000, glosa: 200),
        StatusServico.pago,
      );
    });

    test('retorna PENDENTE quando valorRecebido == 0 e data futura', () {
      final s = _criarServico();
      expect(
        useCase(
          servico: s,
          valorRecebido: 0,
          glosa: 0,
          hoje: DateTime(2024, 10, 14),
        ),
        StatusServico.pendente,
      );
    });

    test(
      'retorna PENDENTE quando valorRecebido == 0 (atrasado requer dataVencimento)',
      () {
        final s = _criarServico();
        expect(
          useCase(
            servico: s,
            valorRecebido: 0,
            glosa: 0,
            hoje: DateTime(2024, 10, 15),
          ),
          StatusServico.pendente,
        );
      },
    );

    test('considera percentual de desconto no valorLiquidoPrevisto', () {
      final s = _criarServico(desconto: 10);
      // valorBruto=1200, liquido=1080
      expect(
        useCase(servico: s, valorRecebido: 1080, glosa: 0),
        StatusServico.pago,
      );
    });

    test('retorna PAGO quando pagou mais que esperado (overpayment)', () {
      final s = _criarServico(); // esperado = 1200
      expect(
        useCase(servico: s, valorRecebido: 1300, glosa: 0),
        StatusServico.pago,
      );
    });
  });
}
