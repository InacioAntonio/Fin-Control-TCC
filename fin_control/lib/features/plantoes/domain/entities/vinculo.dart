enum TipoVinculo { pj, clt, cooperativa, rpa }

extension TipoVinculoLabel on TipoVinculo {
  String get label => const {
        TipoVinculo.pj: 'Pessoa Jurídica (PJ)',
        TipoVinculo.clt: 'CLT',
        TipoVinculo.cooperativa: 'Cooperativa',
        TipoVinculo.rpa: 'RPA / Autônomo',
      }[this]!;

  String get dbValue => const {
        TipoVinculo.pj: 'PJ',
        TipoVinculo.clt: 'CLT',
        TipoVinculo.cooperativa: 'COOPERATIVA',
        TipoVinculo.rpa: 'RPA',
      }[this]!;

  static TipoVinculo fromDb(String? value) => const {
        'PJ': TipoVinculo.pj,
        'CLT': TipoVinculo.clt,
        'COOPERATIVA': TipoVinculo.cooperativa,
        'RPA': TipoVinculo.rpa,
      }[value?.toUpperCase()] ??
      TipoVinculo.pj;
}

class Vinculo {
  final String id;
  final String usuarioId;
  final String hospitalId;
  final TipoVinculo tipo;
  final String? regimeTributario;
  final double aliquotaIss;
  final double aliquotaIr;
  final double aliquotaInss;
  final double aliquotaOutras;
  final String? descricaoOutras;
  final bool ativo;

  const Vinculo({
    required this.id,
    required this.usuarioId,
    required this.hospitalId,
    required this.tipo,
    this.regimeTributario,
    this.aliquotaIss = 0.0,
    this.aliquotaIr = 0.0,
    this.aliquotaInss = 0.0,
    this.aliquotaOutras = 0.0,
    this.descricaoOutras,
    this.ativo = true,
  });

  double get aliquotaTotal =>
      aliquotaIss + aliquotaIr + aliquotaInss + aliquotaOutras;
}
