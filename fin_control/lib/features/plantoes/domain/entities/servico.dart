import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tabela_valor.dart';

enum StatusServico {
  pendente,
  pago,
  pagoParcial,
  atrasado,
  cancelado,
  divergente,
}

enum TipoPlantao { diurno, noturno, feriado, sobreaviso, fimDeSemana }

enum OrigemPlantao { fixo, extra, troca }

enum StatusRelatorio { assinado, pendente }

extension OrigemPlantaoLabel on OrigemPlantao {
  String get label => const {
    OrigemPlantao.fixo: 'Fixo',
    OrigemPlantao.extra: 'Extra / Coringa',
    OrigemPlantao.troca: 'Cobertura / Troca',
  }[this]!;

  String get dbValue => const {
    OrigemPlantao.fixo: 'FIXO',
    OrigemPlantao.extra: 'EXTRA',
    OrigemPlantao.troca: 'TROCA',
  }[this]!;

  static OrigemPlantao? fromDb(String? value) => const {
    'FIXO': OrigemPlantao.fixo,
    'EXTRA': OrigemPlantao.extra,
    'TROCA': OrigemPlantao.troca,
  }[value];
}

/// Rótulo do status na UI e nas planilhas exportadas (RULES.md, R8).
extension StatusServicoLabel on StatusServico {
  String get label => switch (this) {
    StatusServico.pago => 'PAGO',
    StatusServico.pagoParcial => 'PARCIAL',
    StatusServico.atrasado => 'ATRASADO',
    StatusServico.divergente => 'DIVERGENTE',
    StatusServico.cancelado => 'CANCELADO',
    StatusServico.pendente => 'PENDENTE',
  };
}

extension TipoPlantaoLabel on TipoPlantao {
  String get label => const {
    TipoPlantao.diurno: 'Diurno',
    TipoPlantao.noturno: 'Noturno',
    TipoPlantao.feriado: 'Feriado',
    TipoPlantao.sobreaviso: 'Sobreaviso',
    TipoPlantao.fimDeSemana: 'Fim de semana',
  }[this]!;

  String get dbValue => const {
    TipoPlantao.diurno: 'DIURNO',
    TipoPlantao.noturno: 'NOTURNO',
    TipoPlantao.feriado: 'FERIADO',
    TipoPlantao.sobreaviso: 'SOBREAVISO',
    TipoPlantao.fimDeSemana: 'FIM_DE_SEMANA',
  }[this]!;

  static TipoPlantao? fromDb(String? value) => const {
    'DIURNO': TipoPlantao.diurno,
    'NOTURNO': TipoPlantao.noturno,
    'FERIADO': TipoPlantao.feriado,
    'SOBREAVISO': TipoPlantao.sobreaviso,
    'FIM_DE_SEMANA': TipoPlantao.fimDeSemana,
  }[value];
}

class Servico {
  final String id;
  final String usuarioId;
  final TipoServico tipo;
  final DateTime data;
  final double valorHora;
  final double quantidade;
  final int percentualDesconto;
  final double valorRecebidoReal;
  final double glosa;

  /// Glosa contestada: continua devida (agregado mantido pelo gatilho).
  final double glosaContestada;
  final StatusServico status;
  final TipoPlantao? tipoPlantao;
  final OrigemPlantao? origemPlantao;
  final String? observacoes;
  final String? notaFiscal;
  final DateTime? mesCompetencia;
  final StatusRelatorio? statusRelatorio;

  // Novos campos avançados (retrocompatíveis)
  final String? hospitalId;
  final String? vinculoId;
  final DateTime? horaEntrada;
  final DateTime? horaSaida;
  final DiaTipo? diaTipo;
  final ModalidadePlantao? modalidade;
  final DateTime? dataEmissaoNf;
  final DateTime? prazoPagamento;
  final DateTime? dataPagamento;
  final double retencaoIss;
  final double retencaoIr;
  final double retencaoInss;
  final double retencaoOutras;
  final double retencaoTotal;
  final bool confirmado;
  final String? motivoContestacao;
  final DateTime? contestadoEm;

  const Servico({
    required this.id,
    required this.usuarioId,
    required this.tipo,
    required this.data,
    required this.valorHora,
    required this.quantidade,
    this.percentualDesconto = 0,
    required this.valorRecebidoReal,
    this.glosa = 0,
    this.glosaContestada = 0,
    required this.status,
    this.tipoPlantao,
    this.origemPlantao,
    this.observacoes,
    this.notaFiscal,
    this.mesCompetencia,
    this.statusRelatorio,
    this.hospitalId,
    this.vinculoId,
    this.horaEntrada,
    this.horaSaida,
    this.diaTipo,
    this.modalidade,
    this.dataEmissaoNf,
    this.prazoPagamento,
    this.dataPagamento,
    this.retencaoIss = 0.0,
    this.retencaoIr = 0.0,
    this.retencaoInss = 0.0,
    this.retencaoOutras = 0.0,
    this.retencaoTotal = 0.0,
    this.confirmado = true,
    this.motivoContestacao,
    this.contestadoEm,
  });

  /// Dias após a data do plantão em que um pagamento pendente é considerado atrasado.
  static const prazoAtrasoDias = 30;

  /// Já foi contestado pelo médico (motivo persistido no banco).
  bool get foiContestado =>
      motivoContestacao != null && motivoContestacao!.trim().isNotEmpty;

  /// PENDENTE vira ATRASADO por decurso de prazo: a transição é temporal e não
  /// depende de o médico abrir a tela de recebimento.
  StatusServico statusEfetivo({DateTime? hoje}) =>
      calcularStatusEfetivo(status, data, hoje: hoje);

  static StatusServico calcularStatusEfetivo(
    StatusServico status,
    DateTime data, {
    DateTime? hoje,
  }) {
    if (status != StatusServico.pendente) return status;
    final vencimento = data.add(const Duration(days: prazoAtrasoDias));
    return vencimento.isBefore(hoje ?? DateTime.now())
        ? StatusServico.atrasado
        : StatusServico.pendente;
  }

  double get valorBrutoPrevisto => valorHora * quantidade;

  double get valorEsperado {
    if (retencaoTotal > 0) {
      return valorBrutoPrevisto - retencaoTotal;
    }
    return valorBrutoPrevisto * (1 - percentualDesconto / 100);
  }

  double get valorLiquidoPrevisto => valorEsperado;

  /// Quanto ainda falta receber: esperado − recebido − glosa reconhecida
  /// (RN-03). A glosa contestada continua em aberto. Cancelado não tem saldo.
  double get saldoAberto {
    if (status == StatusServico.cancelado) return 0;
    final saldo = valorEsperado - valorRecebidoReal - glosa;
    return saldo > 0 ? saldo : 0;
  }

  /// Ainda falta receber (inclui pagamento parcial e glosa contestada). Fonte
  /// única usada pelo resumo do dashboard e pelo totalizador do histórico.
  bool get aReceber => saldoAberto > 0.01;

  /// Perda financeira real: o que era esperado menos o que entrou na conta.
  /// A glosa explica parte da diferença, mas não a anula — o médico ainda
  /// precisa auditá-la.
  /// Já entrou dinheiro: PAGO ou PAGO_PARCIAL. Fonte única da regra de "recebido"
  /// usada por Home, Financeiro, Relatórios e metas (ver ADR-0005).
  bool get foiRecebido =>
      status == StatusServico.pago || status == StatusServico.pagoParcial;

  /// Mês a que o plantão pertence: a competência, quando informada, ou a data
  /// do plantão. Sempre um único mês (dia 1), em horário local.
  DateTime get mesReferencia {
    final base = mesCompetencia ?? data;
    final local = base.isUtc ? base.toLocal() : base;
    return DateTime(local.year, local.month);
  }

  bool pertenceAoMes(DateTime mes) {
    final ref = mesReferencia;
    return ref.year == mes.year && ref.month == mes.month;
  }

  double get diferenca => valorLiquidoPrevisto - valorRecebidoReal;

  bool get possuiDivergencia => diferenca.abs() > 0.01 || glosa > 0;

  Servico copyWith({
    String? id,
    String? usuarioId,
    TipoServico? tipo,
    DateTime? data,
    double? valorHora,
    double? quantidade,
    int? percentualDesconto,
    double? valorRecebidoReal,
    double? glosa,
    double? glosaContestada,
    StatusServico? status,
    TipoPlantao? tipoPlantao,
    OrigemPlantao? origemPlantao,
    String? observacoes,
    String? notaFiscal,
    DateTime? mesCompetencia,
    StatusRelatorio? statusRelatorio,
    String? hospitalId,
    String? vinculoId,
    DateTime? horaEntrada,
    DateTime? horaSaida,
    DiaTipo? diaTipo,
    ModalidadePlantao? modalidade,
    DateTime? dataEmissaoNf,
    DateTime? prazoPagamento,
    DateTime? dataPagamento,
    double? retencaoIss,
    double? retencaoIr,
    double? retencaoInss,
    double? retencaoOutras,
    double? retencaoTotal,
    bool? confirmado,
    String? motivoContestacao,
    DateTime? contestadoEm,
  }) {
    return Servico(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      tipo: tipo ?? this.tipo,
      data: data ?? this.data,
      valorHora: valorHora ?? this.valorHora,
      quantidade: quantidade ?? this.quantidade,
      percentualDesconto: percentualDesconto ?? this.percentualDesconto,
      valorRecebidoReal: valorRecebidoReal ?? this.valorRecebidoReal,
      glosa: glosa ?? this.glosa,
      glosaContestada: glosaContestada ?? this.glosaContestada,
      status: status ?? this.status,
      tipoPlantao: tipoPlantao ?? this.tipoPlantao,
      origemPlantao: origemPlantao ?? this.origemPlantao,
      observacoes: observacoes ?? this.observacoes,
      notaFiscal: notaFiscal ?? this.notaFiscal,
      mesCompetencia: mesCompetencia ?? this.mesCompetencia,
      statusRelatorio: statusRelatorio ?? this.statusRelatorio,
      hospitalId: hospitalId ?? this.hospitalId,
      vinculoId: vinculoId ?? this.vinculoId,
      horaEntrada: horaEntrada ?? this.horaEntrada,
      horaSaida: horaSaida ?? this.horaSaida,
      diaTipo: diaTipo ?? this.diaTipo,
      modalidade: modalidade ?? this.modalidade,
      dataEmissaoNf: dataEmissaoNf ?? this.dataEmissaoNf,
      prazoPagamento: prazoPagamento ?? this.prazoPagamento,
      dataPagamento: dataPagamento ?? this.dataPagamento,
      retencaoIss: retencaoIss ?? this.retencaoIss,
      retencaoIr: retencaoIr ?? this.retencaoIr,
      retencaoInss: retencaoInss ?? this.retencaoInss,
      retencaoOutras: retencaoOutras ?? this.retencaoOutras,
      retencaoTotal: retencaoTotal ?? this.retencaoTotal,
      confirmado: confirmado ?? this.confirmado,
      motivoContestacao: motivoContestacao ?? this.motivoContestacao,
      contestadoEm: contestadoEm ?? this.contestadoEm,
    );
  }
}
