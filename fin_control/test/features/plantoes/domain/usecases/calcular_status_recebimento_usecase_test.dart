import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';

void main() {
  late CalcularStatusRecebimentoUseCase useCase;

  setUp(() => useCase = const CalcularStatusRecebimentoUseCase());

  Servico criarServico({
    double valorHora = 100,
    double quantidade = 12,
    int desconto = 0,
    double glosa = 0,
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
      glosa: glosa,
      status: StatusServico.pendente,
    );
  }

  group('CalcularStatusRecebimentoUseCase', () {
    test('retorna PAGO quando valor == esperado', () {
      final s = criarServico();
      final resultado = useCase(servico: s, valorRecebido: 1200, glosa: 0);
      expect(resultado.status, StatusServico.pago);
      expect(resultado.diferenca, 0);
    });

    test('retorna PAGO dentro da margem de R\$0.01', () {
      final s = criarServico();
      final resultado = useCase(servico: s, valorRecebido: 1200.005, glosa: 0);
      expect(resultado.status, StatusServico.pago);
      expect(resultado.diferenca, 0);
    });

    test('retorna PAGO_PARCIAL quando pagou menos sem glosa', () {
      final s = criarServico();
      final resultado = useCase(servico: s, valorRecebido: 1000, glosa: 0);
      expect(resultado.status, StatusServico.pagoParcial);
      expect(resultado.diferenca, 200); // 1200 - 0 - 1000
    });

    test('glosa indevida (1200 esperado, glosa 200, recebido 1000) '
        'vira PAGO_PARCIAL com diferença = perda real', () {
      final s = criarServico();
      final resultado = useCase(servico: s, valorRecebido: 1000, glosa: 200);
      expect(resultado.status, StatusServico.pagoParcial);
      expect(resultado.diferenca, 200);
    });

    test('glosa > 0 mesmo com valor recebido integral vai para auditoria', () {
      final s = criarServico();
      final resultado = useCase(servico: s, valorRecebido: 1200, glosa: 50);
      expect(resultado.status, StatusServico.pagoParcial);
    });

    test('sobrepagamento sem glosa → PAGO', () {
      final s = criarServico();
      final resultado = useCase(servico: s, valorRecebido: 1300, glosa: 0);
      expect(resultado.status, StatusServico.pago);
      expect(resultado.diferenca, 0);
    });

    test(
      'Servico.statusEfetivo: PENDENTE com mais de 30 dias vira ATRASADO',
      () {
        final s = criarServico(); // data = 2024-10-14, status pendente
        expect(
          s.statusEfetivo(hoje: DateTime(2024, 11, 10)),
          StatusServico.pendente,
        );
        expect(
          s.statusEfetivo(hoje: DateTime(2024, 11, 14)),
          StatusServico.atrasado,
        );
        expect(
          s
              .copyWith(status: StatusServico.pago)
              .statusEfetivo(hoje: DateTime(2025, 1, 1)),
          StatusServico.pago,
        );
      },
    );

    test('retorna PENDENTE quando valorRecebido == 0 e data futura', () {
      final s = criarServico();
      final resultado = useCase(
        servico: s,
        valorRecebido: 0,
        glosa: 0,
        hoje: DateTime(2024, 10, 14),
      );
      expect(resultado.status, StatusServico.pendente);
      expect(resultado.diferenca, 0);
    });

    test(
      'retorna ATRASADO quando valorRecebido == 0 e passou 30 dias do servico',
      () {
        final s = criarServico(); // data = 2024-10-14
        final resultado = useCase(
          servico: s,
          valorRecebido: 0,
          glosa: 0,
          hoje: DateTime(2024, 11, 15), // > 30 dias após o plantão
        );
        expect(resultado.status, StatusServico.atrasado);
        expect(resultado.diferenca, 0);
      },
    );

    test(
      'retorna PENDENTE quando valorRecebido == 0 e ainda nao passou 30 dias',
      () {
        final s = criarServico(); // data = 2024-10-14
        final resultado = useCase(
          servico: s,
          valorRecebido: 0,
          glosa: 0,
          hoje: DateTime(2024, 10, 20), // < 30 dias após o plantão
        );
        expect(resultado.status, StatusServico.pendente);
        expect(resultado.diferenca, 0);
      },
    );

    test('considera percentual de desconto no valorLiquidoPrevisto', () {
      final s = criarServico(desconto: 10);
      // valorBruto=1200, liquido=1080
      final resultado = useCase(servico: s, valorRecebido: 1080, glosa: 0);
      expect(resultado.status, StatusServico.pago);
      expect(resultado.diferenca, 0);
    });

    test('retorna PAGO quando pagou mais que esperado (overpayment)', () {
      final s = criarServico(); // esperado = 1200
      final resultado = useCase(servico: s, valorRecebido: 1300, glosa: 0);
      expect(resultado.status, StatusServico.pago);
      expect(resultado.diferenca, 0); // overpayment retorna diferenca 0
    });

    test('retorna PENDENTE exatamente no 30o dia (boundary inclusivo)', () {
      final s = criarServico(); // data = 2024-10-14
      final resultado = useCase(
        servico: s,
        valorRecebido: 0,
        glosa: 0,
        hoje: DateTime(2024, 11, 13), // exatamente 30 dias após
      );
      expect(resultado.status, StatusServico.pendente);
      expect(resultado.diferenca, 0);
    });

    test('retorna ATRASADO no dia seguinte ao vencimento (boundary+1)', () {
      final s = criarServico(); // data = 2024-10-14
      final resultado = useCase(
        servico: s,
        valorRecebido: 0,
        glosa: 0,
        hoje: DateTime(2024, 11, 14), // 31 dias após = primeiro dia atrasado
      );
      expect(resultado.status, StatusServico.atrasado);
      expect(resultado.diferenca, 0);
    });

    test(
      'retorna PENDENTE quando glosa > 0 mas valorRecebido == 0 (dentro de 30 dias)',
      () {
        final s = criarServico(glosa: 200);
        final resultado = useCase(
          servico: s,
          valorRecebido: 0,
          glosa: 200,
          hoje: DateTime(2024, 10, 20),
        );
        expect(resultado.status, StatusServico.pendente);
        expect(resultado.diferenca, 0);
      },
    );

    test(
      'retorna ATRASADO quando glosa > 0 mas valorRecebido == 0 (apos 30 dias)',
      () {
        final s = criarServico(glosa: 200); // data = 2024-10-14
        final resultado = useCase(
          servico: s,
          valorRecebido: 0,
          glosa: 200,
          hoje: DateTime(2024, 11, 20), // > 30 dias
        );
        expect(resultado.status, StatusServico.atrasado);
        expect(resultado.diferenca, 0);
      },
    );
  });
}
