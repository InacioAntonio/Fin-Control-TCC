import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/resumo_recebimentos.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

/// Casos C1–C9 da spec 2026-11-11-historico-recebimentos-e-glosas (seção 10).
/// Os mesmos casos rodam no gatilho do banco; os resultados têm que bater.
void main() {
  Recebimento r({
    double valor = 0,
    double glosa = 0,
    SituacaoGlosa? situacao,
    String? motivo,
  }) => Recebimento(
    id: 'r',
    servicoId: 's',
    valorRecebido: valor,
    valorGlosa: glosa,
    situacaoGlosa: situacao,
    motivoGlosa: motivo,
    competencia: DateTime(2026, 11),
  );

  ResumoRecebimentos calc(List<Recebimento> l, {bool cancelado = false}) =>
      ResumoRecebimentos.calcular(
        esperado: 900,
        cancelado: cancelado,
        lancamentos: l,
      );

  void espera(
    ResumoRecebimentos s, {
    required double recebido,
    double glosaRec = 0,
    double glosaCont = 0,
    required double aberto,
    required StatusServico status,
  }) {
    expect(s.recebido, recebido);
    expect(s.glosaReconhecida, glosaRec);
    expect(s.glosaContestada, glosaCont);
    expect(s.saldoAberto, aberto);
    expect(s.status, status);
  }

  test('C1 sem lançamentos → PENDENTE', () {
    espera(calc([]), recebido: 0, aberto: 900, status: StatusServico.pendente);
  });

  test('C2 pagamento integral → PAGO', () {
    espera(
      calc([r(valor: 900)]),
      recebido: 900,
      aberto: 0,
      status: StatusServico.pago,
    );
  });

  test('C3 pagamento parcial → PAGO_PARCIAL com saldo em aberto', () {
    espera(
      calc([r(valor: 500)]),
      recebido: 500,
      aberto: 400,
      status: StatusServico.pagoParcial,
    );
  });

  test('C4 duas partes somam → PAGO', () {
    espera(
      calc([r(valor: 500), r(valor: 400)]),
      recebido: 900,
      aberto: 0,
      status: StatusServico.pago,
    );
  });

  test('C5 glosa reconhecida fecha a conta → PAGO', () {
    espera(
      calc([r(valor: 800, glosa: 100, situacao: SituacaoGlosa.reconhecida)]),
      recebido: 800,
      glosaRec: 100,
      aberto: 0,
      status: StatusServico.pago,
    );
  });

  test('C6 glosa contestada continua devida → DIVERGENTE', () {
    espera(
      calc([
        r(
          valor: 800,
          glosa: 100,
          situacao: SituacaoGlosa.contestada,
          motivo: 'hora extra',
        ),
      ]),
      recebido: 800,
      glosaCont: 100,
      aberto: 100,
      status: StatusServico.divergente,
    );
  });

  test('C7 contestação resolvida (glosa zerada + novo pagamento) → PAGO', () {
    espera(
      calc([r(valor: 800), r(valor: 100)]),
      recebido: 900,
      aberto: 0,
      status: StatusServico.pago,
    );
  });

  test('C8 recebido acima do esperado → PAGO e saldo nunca negativo', () {
    espera(
      calc([r(valor: 950)]),
      recebido: 950,
      aberto: 0,
      status: StatusServico.pago,
    );
  });

  test('C9 cancelado continua CANCELADO', () {
    final s = calc([r(valor: 900)], cancelado: true);
    expect(s.status, StatusServico.cancelado);
  });

  test('tolerância de centavos: diferença ≤ 0,01 fecha como PAGO', () {
    final s = ResumoRecebimentos.calcular(
      esperado: 399.96,
      cancelado: false,
      lancamentos: [r(valor: 399.95)],
    );
    expect(s.status, StatusServico.pago);
  });
}
