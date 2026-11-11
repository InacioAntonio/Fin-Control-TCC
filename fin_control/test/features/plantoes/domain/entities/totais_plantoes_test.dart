import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/totais_plantoes.dart';

void main() {
  const tipo = TipoServico(
    id: 't1',
    usuarioId: 'u1',
    nome: 'UTI',
    valorServico: 0,
  );

  Servico plantao(
    StatusServico status, {
    double valorHora = 100,
    double recebido = 0,
  }) => Servico(
    id: '${status.name}-$valorHora',
    usuarioId: 'u1',
    tipo: tipo,
    data: DateTime(2026, 11, 10),
    valorHora: valorHora,
    quantidade: 1,
    valorRecebidoReal: recebido,
    status: status,
  );

  group('TotaisPlantoes.calcular', () {
    test('lista vazia → zero', () {
      final t = TotaisPlantoes.calcular(const []);
      expect(t.aReceber, 0);
      expect(t.recebido, 0);
      expect(t.previsto, 0);
      expect(t.quantidade, 0);
    });

    test('separa a receber, recebido e previsto; ignora cancelado', () {
      final t = TotaisPlantoes.calcular([
        plantao(StatusServico.pendente, valorHora: 100),
        plantao(StatusServico.atrasado, valorHora: 200),
        plantao(StatusServico.divergente, valorHora: 300),
        plantao(StatusServico.pago, valorHora: 400, recebido: 400),
        plantao(StatusServico.pagoParcial, valorHora: 500, recebido: 250),
        plantao(StatusServico.cancelado, valorHora: 9999),
      ]);

      expect(t.aReceber, 600);
      expect(t.quantidadeAReceber, 3);
      expect(t.recebido, 650);
      expect(t.quantidadeRecebidos, 2);
      expect(t.previsto, 1500);
      expect(t.quantidade, 5);
    });

    test('números dos prints: 399,96 + 900 + 120 = 1.419,96 a receber', () {
      final t = TotaisPlantoes.calcular([
        plantao(StatusServico.pendente, valorHora: 399.96),
        plantao(StatusServico.pendente, valorHora: 900),
        plantao(StatusServico.pendente, valorHora: 120),
      ]);
      expect(t.aReceber, closeTo(1419.96, 0.001));
    });
  });
}
