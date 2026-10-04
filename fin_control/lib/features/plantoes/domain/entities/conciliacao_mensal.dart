import 'package:fin_control/features/plantoes/domain/entities/hospital.dart';

enum StatusConciliacao { aberta, conferida, faturada, paga, divergente }

extension StatusConciliacaoExt on StatusConciliacao {
  String get label => const {
        StatusConciliacao.aberta: 'Aberta',
        StatusConciliacao.conferida: 'Conferida',
        StatusConciliacao.faturada: 'Faturada (NF Emitida)',
        StatusConciliacao.paga: 'Paga',
        StatusConciliacao.divergente: 'Com Divergência',
      }[this]!;

  String get dbValue => const {
        StatusConciliacao.aberta: 'ABERTA',
        StatusConciliacao.conferida: 'CONFERIDA',
        StatusConciliacao.faturada: 'FATURADA',
        StatusConciliacao.paga: 'PAGA',
        StatusConciliacao.divergente: 'DIVERGENTE',
      }[this]!;

  static StatusConciliacao fromDb(String? value) => const {
        'ABERTA': StatusConciliacao.aberta,
        'CONFERIDA': StatusConciliacao.conferida,
        'FATURADA': StatusConciliacao.faturada,
        'PAGA': StatusConciliacao.paga,
        'DIVERGENTE': StatusConciliacao.divergente,
      }[value?.toUpperCase()] ??
      StatusConciliacao.aberta;
}

class ConciliacaoMensal {
  final String id;
  final String usuarioId;
  final String hospitalId;
  final Hospital? hospital;
  final DateTime competencia; // Primeiro dia do mês (ex: 2024-10-01)
  final int totalPlantoes;
  final double totalHoras;
  final double totalPrevistoBruto;
  final double totalRetencoes;
  final double totalPrevistoLiquido;
  final double? depositoRecebido;
  final double diferenca;
  final StatusConciliacao status;
  final DateTime? dataLimiteCobranca;
  final String? espelhoPontoUrl;
  final String? demonstrativoUrl;
  final String? observacoes;

  const ConciliacaoMensal({
    required this.id,
    required this.usuarioId,
    required this.hospitalId,
    this.hospital,
    required this.competencia,
    this.totalPlantoes = 0,
    this.totalHoras = 0.0,
    this.totalPrevistoBruto = 0.0,
    this.totalRetencoes = 0.0,
    this.totalPrevistoLiquido = 0.0,
    this.depositoRecebido,
    this.diferenca = 0.0,
    this.status = StatusConciliacao.aberta,
    this.dataLimiteCobranca,
    this.espelhoPontoUrl,
    this.demonstrativoUrl,
    this.observacoes,
  });

  bool get possuiDivergencia =>
      depositoRecebido != null && (diferenca.abs() > 0.01);
}
