import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

/// Resumo dos lançamentos de um plantão e o status que decorre deles (RN-04).
///
/// A mesma regra roda no gatilho do banco (`recalcular_recebimentos_servico`);
/// os casos C1–C9 da spec têm que dar o mesmo resultado nos dois lados.
class ResumoRecebimentos {
  static const _tolerancia = 0.01;

  final double recebido;
  final double glosaReconhecida;
  final double glosaContestada;

  /// máx(0, esperado − recebido − glosa reconhecida). O valor contestado
  /// continua em aberto.
  final double saldoAberto;
  final StatusServico status;

  const ResumoRecebimentos({
    required this.recebido,
    required this.glosaReconhecida,
    required this.glosaContestada,
    required this.saldoAberto,
    required this.status,
  });

  factory ResumoRecebimentos.calcular({
    required double esperado,
    required bool cancelado,
    required Iterable<Recebimento> lancamentos,
  }) {
    var recebido = 0.0;
    var reconhecida = 0.0;
    var contestada = 0.0;
    var quantidade = 0;

    for (final l in lancamentos) {
      quantidade++;
      recebido += l.valorRecebido;
      switch (l.situacaoGlosa) {
        case SituacaoGlosa.reconhecida:
          reconhecida += l.valorGlosa;
        case SituacaoGlosa.contestada:
          contestada += l.valorGlosa;
        case null:
          break;
      }
    }

    final restante = esperado - recebido - reconhecida;
    final aberto = restante > 0 ? restante : 0.0;

    final StatusServico status;
    if (cancelado) {
      status = StatusServico.cancelado;
    } else if (quantidade == 0) {
      status = StatusServico.pendente;
    } else if (contestada > 0) {
      status = StatusServico.divergente;
    } else if (aberto <= _tolerancia) {
      status = StatusServico.pago;
    } else {
      status = StatusServico.pagoParcial;
    }

    return ResumoRecebimentos(
      recebido: recebido,
      glosaReconhecida: reconhecida,
      glosaContestada: contestada,
      saldoAberto: aberto,
      status: status,
    );
  }
}
