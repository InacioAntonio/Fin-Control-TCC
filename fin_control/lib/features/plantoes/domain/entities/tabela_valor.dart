enum TurnoPlantao { diurno, noturno }

extension TurnoPlantaoExt on TurnoPlantao {
  String get label => const {
        TurnoPlantao.diurno: 'Diurno',
        TurnoPlantao.noturno: 'Noturno',
      }[this]!;

  String get dbValue => const {
        TurnoPlantao.diurno: 'DIURNO',
        TurnoPlantao.noturno: 'NOTURNO',
      }[this]!;

  static TurnoPlantao fromDb(String? value) => const {
        'DIURNO': TurnoPlantao.diurno,
        'NOTURNO': TurnoPlantao.noturno,
      }[value?.toUpperCase()] ??
      TurnoPlantao.diurno;
}

enum DiaTipo { util, fimDeSemana, feriado }

extension DiaTipoExt on DiaTipo {
  String get label => const {
        DiaTipo.util: 'Dia Útil',
        DiaTipo.fimDeSemana: 'Fim de Semana',
        DiaTipo.feriado: 'Feriado',
      }[this]!;

  String get dbValue => const {
        DiaTipo.util: 'UTIL',
        DiaTipo.fimDeSemana: 'FIM_DE_SEMANA',
        DiaTipo.feriado: 'FERIADO',
      }[this]!;

  static DiaTipo fromDb(String? value) => const {
        'UTIL': DiaTipo.util,
        'FIM_DE_SEMANA': DiaTipo.fimDeSemana,
        'FERIADO': DiaTipo.feriado,
      }[value?.toUpperCase()] ??
      DiaTipo.util;
}

enum ModalidadePlantao { presencial, sobreaviso, telemedicina }

extension ModalidadePlantaoExt on ModalidadePlantao {
  String get label => const {
        ModalidadePlantao.presencial: 'Presencial',
        ModalidadePlantao.sobreaviso: 'Sobreaviso',
        ModalidadePlantao.telemedicina: 'Telemedicina',
      }[this]!;

  String get dbValue => const {
        ModalidadePlantao.presencial: 'PRESENCIAL',
        ModalidadePlantao.sobreaviso: 'SOBREAVISO',
        ModalidadePlantao.telemedicina: 'TELEMEDICINA',
      }[this]!;

  static ModalidadePlantao fromDb(String? value) => const {
        'PRESENCIAL': ModalidadePlantao.presencial,
        'SOBREAVISO': ModalidadePlantao.sobreaviso,
        'TELEMEDICINA': ModalidadePlantao.telemedicina,
      }[value?.toUpperCase()] ??
      ModalidadePlantao.presencial;
}

class TabelaValor {
  final String id;
  final String usuarioId;
  final String hospitalId;
  final TurnoPlantao turno;
  final DiaTipo diaTipo;
  final ModalidadePlantao modalidade;
  final double valorHora;
  final DateTime vigenciaInicio;
  final DateTime? vigenciaFim;

  const TabelaValor({
    required this.id,
    required this.usuarioId,
    required this.hospitalId,
    required this.turno,
    required this.diaTipo,
    required this.modalidade,
    required this.valorHora,
    required this.vigenciaInicio,
    this.vigenciaFim,
  });

  bool isVigenteEm(DateTime data) {
    final dataSemHora = DateTime(data.year, data.month, data.day);
    final inicioSemHora =
        DateTime(vigenciaInicio.year, vigenciaInicio.month, vigenciaInicio.day);

    if (dataSemHora.isBefore(inicioSemHora)) return false;
    if (vigenciaFim != null) {
      final fimSemHora =
          DateTime(vigenciaFim!.year, vigenciaFim!.month, vigenciaFim!.day);
      if (dataSemHora.isAfter(fimSemHora)) return false;
    }
    return true;
  }
}
