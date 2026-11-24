import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';

class RecebimentoModel {
  const RecebimentoModel._();

  static Recebimento fromJson(Map<String, dynamic> json) {
    final servico = json['servico'];
    final tipo = servico is Map<String, dynamic> ? servico['tipo'] : null;
    final dataPagamento = json['data_pagamento'] as String?;

    return Recebimento(
      id: json['id'] as String,
      servicoId: json['servico_id'] as String,
      valorRecebido: (json['valor_recebido'] as num).toDouble(),
      valorGlosa: (json['valor_glosa'] as num).toDouble(),
      situacaoGlosa: _situacaoFromDb(json['situacao_glosa'] as String?),
      motivoGlosa: json['motivo_glosa'] as String?,
      dataPagamento: dataPagamento != null
          ? DateTime.tryParse(dataPagamento)
          : null,
      competencia: DateTime.parse(json['competencia'] as String),
      notaFiscal: json['nota_fiscal'] as String?,
      observacoes: json['observacoes'] as String?,
      tipoServicoNome: tipo is Map<String, dynamic>
          ? tipo['nome'] as String?
          : null,
    );
  }

  /// Colunas graváveis. `usuario_id` vem do `auth.uid()` (default da tabela) e o
  /// agregado do plantão é do gatilho, nunca do app.
  static Map<String, dynamic> toJson(Recebimento r) {
    final motivo = r.motivoGlosa?.trim();
    return {
      'servico_id': r.servicoId,
      'valor_recebido': r.valorRecebido,
      'valor_glosa': r.valorGlosa,
      'situacao_glosa': _situacaoToDb(r.situacaoGlosa),
      'motivo_glosa': (motivo == null || motivo.isEmpty) ? null : motivo,
      'data_pagamento': r.dataPagamento == null ? null : _dia(r.dataPagamento!),
      'competencia': _dia(DateTime(r.competencia.year, r.competencia.month)),
      'nota_fiscal': r.notaFiscal,
      'observacoes': r.observacoes,
    };
  }

  static String _dia(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static SituacaoGlosa? _situacaoFromDb(String? raw) => switch (raw) {
    'RECONHECIDA' => SituacaoGlosa.reconhecida,
    'CONTESTADA' => SituacaoGlosa.contestada,
    _ => null,
  };

  static String? _situacaoToDb(SituacaoGlosa? s) => switch (s) {
    SituacaoGlosa.reconhecida => 'RECONHECIDA',
    SituacaoGlosa.contestada => 'CONTESTADA',
    null => null,
  };
}
