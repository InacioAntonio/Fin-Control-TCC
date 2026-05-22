import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

enum StatusServico {
  pendente,
  pago,
  pagoParcial,
  atrasado,
  cancelado,
  divergente,
}

enum TipoPlantao { diurno, noturno, feriado, sobreaviso, fimDeSemana }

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
  final StatusServico status;
  final TipoPlantao? tipoPlantao;
  final String? observacoes;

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
    required this.status,
    this.tipoPlantao,
    this.observacoes,
  });

  double get valorBrutoPrevisto => valorHora * quantidade;

  double get valorEsperado =>
      valorBrutoPrevisto * (1 - percentualDesconto / 100);

  double get valorLiquidoPrevisto => valorEsperado;

  double get diferenca => valorLiquidoPrevisto - glosa - valorRecebidoReal;

  double get divergencia => valorRecebidoReal - valorEsperado;

  bool get possuiDivergencia => diferenca.abs() > 0.01;
}
