import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/conciliacao_mensal.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_conciliacao_mensal_usecase.dart';

void main() {
  late CalcularConciliacaoMensalUseCase useCase;

  setUp(() {
    useCase = const CalcularConciliacaoMensalUseCase();
  });

  Servico criarServico({
    required double valorHora,
    required double quantidade,
    double retencaoTotal = 0.0,
  }) {
    return Servico(
      id: 's1',
      usuarioId: 'u1',
      tipo: const TipoServico(
        id: 't1',
        usuarioId: 'u1',
        nome: 'Plantão Geral',
        valorServico: 100,
      ),
      data: DateTime(2024, 10, 10),
      valorHora: valorHora,
      quantidade: quantidade,
      valorRecebidoReal: 0,
      status: StatusServico.pendente,
      retencaoTotal: retencaoTotal,
    );
  }

  group('CalcularConciliacaoMensalUseCase', () {
    test('consolida totais de plantões e horas do mês corretamente', () {
      final plantoes = [
        criarServico(valorHora: 100.0, quantidade: 12.0, retencaoTotal: 60.0),
        criarServico(valorHora: 100.0, quantidade: 12.0, retencaoTotal: 60.0),
        criarServico(valorHora: 150.0, quantidade: 6.0, retencaoTotal: 45.0),
      ];

      final res = useCase(
        usuarioId: 'u1',
        hospitalId: 'h1',
        competencia: DateTime(2024, 10, 1),
        plantoesDoMes: plantoes,
      );

      expect(res.totalPlantoes, 3);
      expect(res.totalHoras, 30.0); // 12 + 12 + 6
      expect(res.totalPrevistoBruto, 3300.0); // 1200 + 1200 + 900
      expect(res.totalRetencoes, 165.0); // 60 + 60 + 45
      expect(res.totalPrevistoLiquido, 3135.0); // 3300 - 165
      expect(res.status, StatusConciliacao.aberta);
    });

    test(
      'retorna status PAGA quando deposito recebido for exatamente igual ao liquido',
      () {
        final plantoes = [
          criarServico(
            valorHora: 100.0,
            quantidade: 12.0,
            retencaoTotal: 100.0,
          ),
        ];

        final res = useCase(
          usuarioId: 'u1',
          hospitalId: 'h1',
          competencia: DateTime(2024, 10, 1),
          plantoesDoMes: plantoes,
          depositoRecebido: 1100.0, // 1200 - 100
        );

        expect(res.depositoRecebido, 1100.0);
        expect(res.diferenca, 0.0);
        expect(res.status, StatusConciliacao.paga);
        expect(res.possuiDivergencia, isFalse);
      },
    );

    test('retorna status DIVERGENTE quando ha diferenca no deposito', () {
      final plantoes = [
        criarServico(valorHora: 100.0, quantidade: 12.0, retencaoTotal: 0.0),
      ];

      final res = useCase(
        usuarioId: 'u1',
        hospitalId: 'h1',
        competencia: DateTime(2024, 10, 1),
        plantoesDoMes: plantoes,
        depositoRecebido:
            1000.0, // Previsto = 1200, Depositado = 1000 -> Dif = 200
      );

      expect(res.diferenca, 200.0);
      expect(res.status, StatusConciliacao.divergente);
      expect(res.possuiDivergencia, isTrue);
    });
  });
}
