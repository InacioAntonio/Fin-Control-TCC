import 'package:intl/intl.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/services/mapear_colunas_importacao.dart';
import 'package:fin_control/features/plantoes/domain/usecases/validar_observacao_lgpd_usecase.dart';

/// Máximo de plantões por arquivo (spec, RNF Limite).
const limiteLinhasImportacao = 1000;

/// Horas quando a coluna está vazia (RN-02).
const horasPadraoImportacao = 12.0;

/// Interpreta as linhas brutas da planilha (células `String`, `num`,
/// `DateTime` ou `null`) contra os serviços e plantões do usuário e devolve a
/// prévia (RN-01..RN-10). Puro: não grava nem busca nada.
PreviaImportacao interpretarLinhasImportacao({
  required String nomeArquivo,
  required List<List<Object?>> linhas,
  required List<TipoServico> servicos,
  required List<Servico> plantoes,
  ValidarObservacaoLgpdUseCase validarLgpd =
      const ValidarObservacaoLgpdUseCase(),
}) {
  final cabecalho = localizarCabecalho(linhas);
  final dados = [
    for (var i = cabecalho.indiceLinha + 1; i < linhas.length; i++)
      if (!linhaVazia(linhas[i])) (numero: i + 1, celulas: linhas[i]),
  ];

  final servicoPorNome = {
    for (final s in servicos) normalizarNomeServico(s.nome): s,
  };
  final existentes = plantoes.where((p) => p.status != StatusServico.cancelado);
  final aceitas = <LinhaImportacao>[];
  final resultado = <LinhaImportacao>[];

  for (final linha in dados) {
    final leitor = _Leitor(linha.celulas, cabecalho.colunaDoCampo);
    if (_ehTotalOuRodape(leitor.bruto(CampoImportacao.data))) continue;

    final interpretada = _interpretar(
      linha.numero,
      leitor,
      servicoPorNome,
      validarLgpd,
    );
    if (interpretada.situacao == SituacaoLinha.erro) {
      resultado.add(interpretada);
      continue;
    }
    final duplicada =
        existentes.any((p) => _mesmoPlantao(interpretada, p)) ||
        aceitas.any((a) => _mesmaLinha(interpretada, a));
    final linhaFinal = duplicada
        ? _comSituacao(interpretada, SituacaoLinha.duplicada)
        : interpretada;
    aceitas.add(linhaFinal);
    resultado.add(linhaFinal);
  }

  if (resultado.isEmpty) {
    throw const PlanilhaInvalida(
      'A planilha não tem nenhum plantão abaixo do cabeçalho.',
    );
  }
  if (resultado.length > limiteLinhasImportacao) {
    throw PlanilhaInvalida(
      'A planilha tem ${resultado.length} linhas; o limite é '
      '1.000 por importação. Divida o arquivo e importe em partes.',
    );
  }

  return PreviaImportacao(
    nomeArquivo: nomeArquivo,
    linhas: resultado,
    colunas: cabecalho.reconhecidas,
  );
}

/// Linha Total e rodapé do arquivo exportado: texto na coluna Data que não é
/// data ("Total", "Fin-Control · …", "Gerado em …").
bool _ehTotalOuRodape(Object? data) {
  if (data is! String) return false;
  final t = normalizarTexto(data);
  return t.startsWith('total') ||
      t.startsWith('fin control') ||
      t.startsWith('gerado em');
}

LinhaImportacao _interpretar(
  int numero,
  _Leitor l,
  Map<String, TipoServico> servicoPorNome,
  ValidarObservacaoLgpdUseCase validarLgpd,
) {
  final erros = <String>[];
  final avisos = <String>[];

  // RN-01: obrigatórias.
  final data = l.data(
    CampoImportacao.data,
    vazio: 'Informe a data do plantão',
    erros: erros,
  );
  final servico = l.texto(CampoImportacao.servico) ?? '';
  if (servico.isEmpty) erros.add('Informe o serviço (local)');
  final valorEsperado = l.valor(
    CampoImportacao.valorEsperado,
    vazio: 'Informe o valor esperado',
    erros: erros,
  );
  if (valorEsperado != null && valorEsperado == 0) {
    erros.add('O valor esperado deve ser maior que 0,00');
  }

  // RN-02: horas.
  final horas =
      l.valor(CampoImportacao.horas, erros: erros) ?? horasPadraoImportacao;
  if (horas <= 0 && !l.vazio(CampoImportacao.horas)) {
    erros.add('As horas devem ser maiores que 0');
  }

  // O banco guarda o valor/hora com 2 casas: avisa quando a divisão não fecha.
  if (valorEsperado != null && valorEsperado > 0 && horas > 0) {
    final teste = LinhaImportacao(
      numero: numero,
      valorEsperado: valorEsperado,
      horas: horas,
      situacao: SituacaoLinha.nova,
    );
    if (teste.valorArredondado) {
      avisos.add(
        'R\$ ${formatarMoedaCampo(valorEsperado)} em '
        '${NumberFormat.decimalPattern('pt_BR').format(horas)} h não fecha em '
        'centavos por hora: o plantão fica com '
        'R\$ ${formatarMoedaCampo(teste.valorGravado)} '
        '(R\$ ${formatarMoedaCampo(teste.valorHora)}/h)',
      );
    }
  }

  // RN-10: valores do pagamento.
  final recebido = l.valor(CampoImportacao.recebido, erros: erros) ?? 0;
  final glosaRec = l.valor(CampoImportacao.glosaReconhecida, erros: erros) ?? 0;
  final glosaCont = l.valor(CampoImportacao.glosaContestada, erros: erros) ?? 0;

  // RN-03: competência (inválida não bloqueia: vale o mês da data).
  final competencia = l.competencia(CampoImportacao.competencia, avisos);

  // RN-09: rótulos.
  final tipoPlantao = l.rotulo(
    CampoImportacao.tipoPlantao,
    _tiposPlantao,
    'Tipo de plantão',
    avisos,
  );
  final origem = l.rotulo(CampoImportacao.origem, _origens, 'Origem', avisos);

  // RN-07: só CANCELADO vale da coluna Status.
  final status = l.texto(CampoImportacao.status);
  final cancelado = status != null && normalizarTexto(status) == 'cancelado';

  // LGPD.
  final observacoes = l.texto(CampoImportacao.observacoes);
  final violacaoLgpd = validarLgpd(observacoes);
  if (violacaoLgpd != null) erros.add(violacaoLgpd);

  return LinhaImportacao(
    numero: numero,
    data: data,
    servico: servico,
    servicoExistente: servicoPorNome[normalizarNomeServico(servico)],
    valorEsperado: valorEsperado,
    horas: horas > 0 ? horas : horasPadraoImportacao,
    recebido: recebido,
    glosaReconhecida: glosaRec,
    glosaContestada: glosaCont,
    competencia: competencia,
    tipoPlantao: tipoPlantao,
    origem: origem,
    cancelado: cancelado,
    notaFiscal: l.texto(CampoImportacao.notaFiscal),
    observacoes: observacoes,
    situacao: erros.isEmpty ? SituacaoLinha.nova : SituacaoLinha.erro,
    erros: erros,
    avisos: avisos,
  );
}

/// RN-05: mesmo serviço, mesmo dia e mesmo turno (turno vazio casa com
/// qualquer um).
bool _mesmoPlantao(LinhaImportacao l, Servico p) {
  final existente = l.servicoExistente;
  if (existente == null || existente.id != p.tipo.id) return false;
  final dia = p.data.isUtc ? p.data.toLocal() : p.data;
  return _mesmoDia(l.data!, dia) && _mesmoTurno(l.tipoPlantao, p.tipoPlantao);
}

bool _mesmaLinha(LinhaImportacao a, LinhaImportacao b) =>
    normalizarNomeServico(a.servico) == normalizarNomeServico(b.servico) &&
    _mesmoDia(a.data!, b.data!) &&
    _mesmoTurno(a.tipoPlantao, b.tipoPlantao);

bool _mesmoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool _mesmoTurno(TipoPlantao? a, TipoPlantao? b) =>
    a == null || b == null || a == b;

LinhaImportacao _comSituacao(LinhaImportacao l, SituacaoLinha situacao) =>
    LinhaImportacao(
      numero: l.numero,
      data: l.data,
      servico: l.servico,
      servicoExistente: l.servicoExistente,
      valorEsperado: l.valorEsperado,
      horas: l.horas,
      recebido: l.recebido,
      glosaReconhecida: l.glosaReconhecida,
      glosaContestada: l.glosaContestada,
      competencia: l.competencia,
      tipoPlantao: l.tipoPlantao,
      origem: l.origem,
      cancelado: l.cancelado,
      notaFiscal: l.notaFiscal,
      observacoes: l.observacoes,
      situacao: situacao,
      erros: l.erros,
      avisos: l.avisos,
    );

/// Rótulos aceitos (normalizados): o do app, o do banco e apelidos comuns.
final _tiposPlantao = <String, TipoPlantao>{
  for (final t in TipoPlantao.values) ...{
    normalizarTexto(t.label): t,
    normalizarTexto(t.dbValue): t,
  },
  'dia': TipoPlantao.diurno,
  'noite': TipoPlantao.noturno,
  'fds': TipoPlantao.fimDeSemana,
};

final _origens = <String, OrigemPlantao>{
  for (final o in OrigemPlantao.values) ...{
    normalizarTexto(o.label): o,
    normalizarTexto(o.dbValue): o,
  },
  'coringa': OrigemPlantao.extra,
  'cobertura': OrigemPlantao.troca,
};

/// Lê as células de uma linha pelo campo, convertendo e anotando erros.
class _Leitor {
  final List<Object?> celulas;
  final Map<CampoImportacao, int> colunas;

  _Leitor(this.celulas, this.colunas);

  Object? bruto(CampoImportacao campo) {
    final i = colunas[campo];
    if (i == null || i >= celulas.length) return null;
    final c = celulas[i];
    return (c is String && c.trim().isEmpty) ? null : c;
  }

  bool vazio(CampoImportacao campo) => bruto(campo) == null;

  String? texto(CampoImportacao campo) => switch (bruto(campo)) {
    null => null,
    final num n when n == n.roundToDouble() => n.toInt().toString(),
    final Object o => o.toString().trim(),
  };

  /// Valor em R$ ou número (RN-10). Negativo ou ilegível vira erro.
  double? valor(
    CampoImportacao campo, {
    String? vazio,
    required List<String> erros,
  }) {
    final c = bruto(campo);
    if (c == null) {
      if (vazio != null) erros.add(vazio);
      return null;
    }
    if (c is String && c.trimLeft().startsWith('=')) {
      erros.add(
        '${campo.rotulo} é uma fórmula; no Excel, copie a coluna e cole '
        'como valores',
      );
      return null;
    }
    final double? numero = switch (c) {
      num n => n.toDouble(),
      String s when RegExp(r'^\s*(-|\()').hasMatch(s) => -1,
      String s => tryParseMoeda(s),
      _ => null,
    };
    if (numero == null) {
      erros.add('${campo.rotulo} inválido: "$c"');
      return null;
    }
    if (numero < 0) {
      erros.add('${campo.rotulo} não pode ser negativo');
      return null;
    }
    return numero;
  }

  DateTime? data(
    CampoImportacao campo, {
    required String vazio,
    required List<String> erros,
  }) {
    final c = bruto(campo);
    if (c == null) {
      erros.add(vazio);
      return null;
    }
    final d = lerData(c);
    if (d == null) erros.add('Data inválida: "$c" (use DD/MM/AAAA)');
    return d;
  }

  DateTime? competencia(CampoImportacao campo, List<String> avisos) {
    final c = bruto(campo);
    if (c == null) return null;
    final d = lerCompetencia(c);
    if (d == null) {
      avisos.add('Competência "$c" não reconhecida; vale o mês da data');
    }
    return d;
  }

  T? rotulo<T>(
    CampoImportacao campo,
    Map<String, T> aceitos,
    String nome,
    List<String> avisos,
  ) {
    final t = texto(campo);
    if (t == null) return null;
    final valor = aceitos[normalizarTexto(t)];
    if (valor == null) {
      avisos.add('$nome "$t" não reconhecido; ficou em branco');
    }
    return valor;
  }
}

/// Data do dia a partir de célula de data, número de série do Excel ou texto
/// `DD/MM/AAAA` (também `D/M/AA`) e `AAAA-MM-DD`.
DateTime? lerData(Object celula) {
  if (celula is DateTime) {
    return DateTime(celula.year, celula.month, celula.day);
  }
  if (celula is num) return _serialExcel(celula);
  if (celula is! String) return null;
  final t = celula.trim();

  final br = RegExp(
    r'^(\d{1,2})[/.-](\d{1,2})[/.-](\d{2}|\d{4})$',
  ).firstMatch(t);
  if (br != null) {
    var ano = int.parse(br[3]!);
    if (ano < 100) ano += 2000;
    return _dataValida(ano, int.parse(br[2]!), int.parse(br[1]!));
  }
  final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(t);
  if (iso != null) {
    return _dataValida(
      int.parse(iso[1]!),
      int.parse(iso[2]!),
      int.parse(iso[3]!),
    );
  }
  return null;
}

/// Mês (dia 1) a partir de célula de data ou texto `MM/AAAA`, `AAAA-MM` ou
/// uma data completa.
DateTime? lerCompetencia(Object celula) {
  if (celula is String) {
    final t = celula.trim();
    final br = RegExp(r'^(\d{1,2})/(\d{4})$').firstMatch(t);
    if (br != null) {
      return _mesValido(int.parse(br[2]!), int.parse(br[1]!));
    }
    final iso = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(t);
    if (iso != null) {
      return _mesValido(int.parse(iso[1]!), int.parse(iso[2]!));
    }
  }
  final d = lerData(celula);
  return d == null ? null : DateTime(d.year, d.month);
}

DateTime? _serialExcel(num serial) {
  // Datas entre 1954 e 2119; fora disso é número qualquer, não data.
  if (serial < 20000 || serial > 80000) return null;
  final d = DateTime.utc(1899, 12, 30).add(Duration(days: serial.floor()));
  return DateTime(d.year, d.month, d.day);
}

DateTime? _dataValida(int ano, int mes, int dia) {
  if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return null;
  final d = DateTime(ano, mes, dia);
  return (d.month == mes && d.day == dia) ? d : null;
}

DateTime? _mesValido(int ano, int mes) =>
    (mes < 1 || mes > 12) ? null : DateTime(ano, mes);
