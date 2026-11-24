/// Situação de uma glosa (valor retido pelo hospital).
///
/// - [reconhecida]: o médico concorda; é perda aceita e fecha a conta.
/// - [contestada]: o médico discorda; o valor continua devido.
enum SituacaoGlosa { reconhecida, contestada }

/// Um pagamento (lançamento) de um plantão. O total recebido do plantão é
/// sempre a soma dos lançamentos (ADR-0006).
class Recebimento {
  final String id;
  final String servicoId;
  final double valorRecebido;
  final double valorGlosa;
  final SituacaoGlosa? situacaoGlosa;
  final String? motivoGlosa;
  final DateTime? dataPagamento;

  /// Sempre o dia 1 do mês a que o pagamento pertence.
  final DateTime competencia;
  final String? notaFiscal;
  final String? observacoes;

  /// Nome do tipo do plantão (só preenchido ao listar por competência), para
  /// agrupar o recebido por tipo.
  final String? tipoServicoNome;

  const Recebimento({
    required this.id,
    required this.servicoId,
    required this.valorRecebido,
    this.valorGlosa = 0,
    this.situacaoGlosa,
    this.motivoGlosa,
    this.dataPagamento,
    required this.competencia,
    this.notaFiscal,
    this.observacoes,
    this.tipoServicoNome,
  });

  bool get temGlosa => valorGlosa > 0;
}

/// RN-02: valida um lançamento e devolve os erros por campo (vazio = válido).
/// Chaves: `valor`, `glosa`, `situacao`, `motivo`.
Map<String, String> validarRecebimento({
  required double valorRecebido,
  required double valorGlosa,
  SituacaoGlosa? situacaoGlosa,
  String? motivoGlosa,
}) {
  final erros = <String, String>{};

  if (valorRecebido < 0) {
    erros['valor'] = 'O valor recebido não pode ser negativo';
  }
  if (valorGlosa < 0) {
    erros['glosa'] = 'A glosa não pode ser negativa';
  }
  if (erros.isNotEmpty) return erros;

  if (valorRecebido <= 0 && valorGlosa <= 0) {
    erros['valor'] = 'Informe o valor recebido ou o valor da glosa';
    return erros;
  }
  if (valorGlosa > 0 && situacaoGlosa == null) {
    erros['situacao'] = 'Diga se você reconhece ou contesta a glosa';
  }
  if (situacaoGlosa == SituacaoGlosa.contestada &&
      (motivoGlosa == null || motivoGlosa.trim().isEmpty)) {
    erros['motivo'] = 'Descreva o motivo da contestação';
  }
  return erros;
}
