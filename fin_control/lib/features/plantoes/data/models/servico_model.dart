import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tabela_valor.dart';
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
    super.glosaContestada,
    required super.status,
    super.tipoPlantao,
    super.origemPlantao,
    super.observacoes,
    super.notaFiscal,
    super.mesCompetencia,
    super.statusRelatorio,
    super.hospitalId,
    super.vinculoId,
    super.horaEntrada,
    super.horaSaida,
    super.diaTipo,
    super.modalidade,
    super.dataEmissaoNf,
    super.prazoPagamento,
    super.dataPagamento,
    super.retencaoIss,
    super.retencaoIr,
    super.retencaoInss,
    super.retencaoOutras,
    super.retencaoTotal,
    super.confirmado,
    super.motivoContestacao,
    super.contestadoEm,
  });

  factory ServicoModel.fromJson(Map<String, dynamic> json) {
    final tipoJson = json['tipo'];
    final TipoServico tipo;
    if (tipoJson is Map<String, dynamic>) {
      tipo = TipoServicoModel.fromJson(tipoJson).toEntity();
    } else {
      tipo = TipoServico(
        id: (json['tipo_servico_id'] as String?) ?? 'desconhecido',
        usuarioId: (json['usuario_id'] as String?) ?? '',
        nome: 'Serviço',
        valorServico: (json['valor_hora'] as num?)?.toDouble() ?? 0.0,
      );
    }

    final dataServico = DateTime.parse(json['data'] as String);

    return ServicoModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      tipo: tipo,
      data: dataServico,
      valorHora: (json['valor_hora'] as num).toDouble(),
      quantidade: (json['quantidade'] as num).toDouble(),
      percentualDesconto: (json['percentual_desconto'] as num?)?.toInt() ?? 0,
      valorRecebidoReal:
          (json['valor_recebido_real'] as num?)?.toDouble() ?? 0.0,
      glosa: (json['glosa'] as num?)?.toDouble() ?? 0.0,
      glosaContestada: (json['glosa_contestada'] as num?)?.toDouble() ?? 0.0,
      status: Servico.calcularStatusEfetivo(
        _parseStatus(json['status'] as String?),
        dataServico,
      ),
      tipoPlantao: TipoPlantaoLabel.fromDb(json['tipo_plantao'] as String?),
      origemPlantao: OrigemPlantaoLabel.fromDb(
        json['origem_plantao'] as String?,
      ),
      observacoes: json['observacoes'] as String?,
      notaFiscal: json['nota_fiscal'] as String?,
      mesCompetencia: json['mes_competencia'] != null
          ? DateTime.tryParse(json['mes_competencia'] as String)
          : null,
      statusRelatorio: _parseStatusRelatorio(
        json['status_relatorio'] as String?,
      ),
      hospitalId: json['hospital_id'] as String?,
      vinculoId: json['vinculo_id'] as String?,
      horaEntrada: json['hora_entrada'] != null
          ? DateTime.tryParse(json['hora_entrada'] as String)
          : null,
      horaSaida: json['hora_saida'] != null
          ? DateTime.tryParse(json['hora_saida'] as String)
          : null,
      diaTipo: DiaTipoExt.fromDb(json['dia_tipo'] as String?),
      modalidade: ModalidadePlantaoExt.fromDb(json['modalidade'] as String?),
      dataEmissaoNf: json['data_emissao_nf'] != null
          ? DateTime.tryParse(json['data_emissao_nf'] as String)
          : null,
      prazoPagamento: json['prazo_pagamento'] != null
          ? DateTime.tryParse(json['prazo_pagamento'] as String)
          : null,
      dataPagamento: json['data_pagamento'] != null
          ? DateTime.tryParse(json['data_pagamento'] as String)
          : null,
      retencaoIss: (json['retencao_iss'] as num?)?.toDouble() ?? 0.0,
      retencaoIr: (json['retencao_ir'] as num?)?.toDouble() ?? 0.0,
      retencaoInss: (json['retencao_inss'] as num?)?.toDouble() ?? 0.0,
      retencaoOutras: (json['retencao_outras'] as num?)?.toDouble() ?? 0.0,
      retencaoTotal: (json['retencao_total'] as num?)?.toDouble() ?? 0.0,
      confirmado: (json['confirmado'] as bool?) ?? true,
      motivoContestacao: json['motivo_contestacao'] as String?,
      contestadoEm: json['contestado_em'] != null
          ? DateTime.tryParse(json['contestado_em'] as String)
          : null,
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
      if (origemPlantao != null) 'origem_plantao': origemPlantao!.dbValue,
      if (observacoes != null) 'observacoes': observacoes,
      if (notaFiscal != null) 'nota_fiscal': notaFiscal,
      if (mesCompetencia != null)
        'mes_competencia': mesCompetencia!.toIso8601String(),
      if (statusRelatorio != null)
        'status_relatorio': statusRelatorio == StatusRelatorio.assinado
            ? 'ASSINADO'
            : 'PENDENTE',
      if (hospitalId != null) 'hospital_id': hospitalId,
      if (vinculoId != null) 'vinculo_id': vinculoId,
      if (horaEntrada != null) 'hora_entrada': horaEntrada!.toIso8601String(),
      if (horaSaida != null) 'hora_saida': horaSaida!.toIso8601String(),
      if (diaTipo != null) 'dia_tipo': diaTipo!.dbValue,
      if (modalidade != null) 'modalidade': modalidade!.dbValue,
      if (dataEmissaoNf != null)
        'data_emissao_nf': dataEmissaoNf!.toIso8601String().split('T').first,
      if (prazoPagamento != null)
        'prazo_pagamento': prazoPagamento!.toIso8601String().split('T').first,
      if (dataPagamento != null)
        'data_pagamento': dataPagamento!.toIso8601String().split('T').first,
      'retencao_iss': retencaoIss,
      'retencao_ir': retencaoIr,
      'retencao_inss': retencaoInss,
      'retencao_outras': retencaoOutras,
      'retencao_total': retencaoTotal,
      'confirmado': confirmado,
      if (motivoContestacao != null) 'motivo_contestacao': motivoContestacao,
      if (contestadoEm != null)
        'contestado_em': contestadoEm!.toIso8601String(),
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
