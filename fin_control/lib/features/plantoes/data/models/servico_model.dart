import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/data/models/tipo_servico_model.dart';

class ServicoModel extends Servico {
  const ServicoModel({
    required super.id,
    required super.usuarioId,
    required super.tipo,
    required super.data,
    required super.valorHora,
    required super.quantidade,
    super.percentualDesconto,
    required super.valorRecebidoReal,
    super.glosa,
    required super.status,
    super.tipoPlantao,
    super.observacoes,
    super.notaFiscal,
    super.mesCompetencia,
    super.statusRelatorio,
  });

  factory ServicoModel.fromJson(Map<String, dynamic> json) {
    return ServicoModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      tipo: TipoServicoModel.fromJson(
        json['tipo'] as Map<String, dynamic>,
      ).toEntity(),
      data: DateTime.parse(json['data'] as String),
      valorHora: (json['valor_hora'] as num).toDouble(),
      quantidade: (json['quantidade'] as num).toDouble(),
      percentualDesconto: (json['percentual_desconto'] as num?)?.toInt() ?? 0,
      valorRecebidoReal:
          (json['valor_recebido_real'] as num?)?.toDouble() ?? 0.0,
      glosa: (json['glosa'] as num?)?.toDouble() ?? 0.0,
      status: _parseStatus(json['status'] as String?),
      tipoPlantao: TipoPlantaoLabel.fromDb(json['tipo_plantao'] as String?),
      observacoes: json['observacoes'] as String?,
      notaFiscal: json['nota_fiscal'] as String?,
      mesCompetencia: json['mes_competencia'] != null
          ? DateTime.tryParse(json['mes_competencia'] as String)
          : null,
      statusRelatorio: _parseStatusRelatorio(json['status_relatorio'] as String?),
    );
  }

  static StatusRelatorio? _parseStatusRelatorio(String? raw) {
    const map = {
      'ASSINADO': StatusRelatorio.assinado,
      'PENDENTE': StatusRelatorio.pendente,
    };
    return map[raw?.toUpperCase()];
  }

  static StatusServico _parseStatus(String? raw) {
    const map = {
      'PENDENTE': StatusServico.pendente,
      'PAGO': StatusServico.pago,
      'PAGO_PARCIAL': StatusServico.pagoParcial,
      'ATRASADO': StatusServico.atrasado,
      'CANCELADO': StatusServico.cancelado,
      'DIVERGENTE': StatusServico.divergente,
    };
    return map[raw?.toUpperCase()] ?? StatusServico.pendente;
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'usuario_id': usuarioId,
      'tipo_servico_id': tipo.id,
      'data': data.toIso8601String(),
      'valor_hora': valorHora,
      'quantidade': quantidade,
      'percentual_desconto': percentualDesconto,
      'valor_recebido_real': valorRecebidoReal,
      'glosa': glosa,
      'status': statusToDb(status),
      if (tipoPlantao != null) 'tipo_plantao': tipoPlantao!.dbValue,
      if (observacoes != null) 'observacoes': observacoes,
      if (notaFiscal != null) 'nota_fiscal': notaFiscal,
      if (mesCompetencia != null)
        'mes_competencia': mesCompetencia!.toIso8601String(),
      if (statusRelatorio != null)
        'status_relatorio': statusRelatorio == StatusRelatorio.assinado
            ? 'ASSINADO'
            : 'PENDENTE',
    };
    if (id.isNotEmpty) {
      json['id'] = id;
    }
    return json;
  }

  static String statusToDb(StatusServico s) => const {
    StatusServico.pendente: 'PENDENTE',
    StatusServico.pago: 'PAGO',
    StatusServico.pagoParcial: 'PAGO_PARCIAL',
    StatusServico.atrasado: 'ATRASADO',
    StatusServico.cancelado: 'CANCELADO',
    StatusServico.divergente: 'DIVERGENTE',
  }[s]!;
}
