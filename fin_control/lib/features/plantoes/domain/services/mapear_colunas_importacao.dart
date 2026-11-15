import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';

/// Nomes aceitos para cada campo, já normalizados (`normalizarTexto`). O
/// primeiro é o rótulo do relatório Plantões (spec, seção 7).
const _sinonimos = <CampoImportacao, List<String>>{
  CampoImportacao.data: ['data', 'dia', 'data do plantao', 'data plantao'],
  CampoImportacao.competencia: [
    'competencia',
    'mes',
    'mes de referencia',
    'mes referencia',
    'mes competencia',
    'referencia',
  ],
  CampoImportacao.servico: [
    'servico local',
    'servico',
    'local',
    'hospital',
    'unidade',
    'instituicao',
    'clinica',
    'estabelecimento',
    'local do plantao',
  ],
  CampoImportacao.tipoPlantao: [
    'tipo de plantao',
    'tipo plantao',
    'tipo',
    'turno',
    'periodo',
  ],
  CampoImportacao.origem: ['origem'],
  CampoImportacao.horas: [
    'horas',
    'carga horaria',
    'duracao',
    'ch',
    'qtd horas',
    'quantidade de horas',
  ],
  CampoImportacao.valorEsperado: [
    'valor esperado',
    'valor',
    'valor previsto',
    'valor bruto',
    'valor do plantao',
    'honorario',
    'honorarios',
    'previsto',
  ],
  CampoImportacao.recebido: [
    'recebido',
    'valor recebido',
    'valor pago',
    'pago',
  ],
  CampoImportacao.glosaReconhecida: ['glosa reconhecida', 'glosa'],
  CampoImportacao.glosaContestada: ['glosa contestada', 'contestada'],
  CampoImportacao.status: ['status', 'situacao'],
  CampoImportacao.notaFiscal: ['nota fiscal', 'nf', 'numero nf', 'n nf'],
  CampoImportacao.observacoes: [
    'observacoes',
    'observacao',
    'obs',
    'anotacoes',
  ],
};

/// Colunas que parecem um campo mas são outra coisa: nunca são mapeadas
/// ("Valor/hora" não é o valor do plantão; "Em aberto" é calculado).
const _naoConfundir = [
  'valor hora',
  'valor por hora',
  'em aberto',
  'a receber',
  'saldo',
  'data de pagamento',
  'data do pagamento',
  'data pagamento',
];

/// Quantas linhas não vazias do topo podem ter título antes do cabeçalho.
const _linhasProcuradasNoTopo = 10;

/// Cabeçalho encontrado: em que linha está e que coluna preenche cada campo.
class CabecalhoImportacao {
  /// Índice (base 0) da linha do cabeçalho em `linhas`.
  final int indiceLinha;
  final Map<CampoImportacao, int> colunaDoCampo;
  final List<ColunaReconhecida> reconhecidas;

  const CabecalhoImportacao({
    required this.indiceLinha,
    required this.colunaDoCampo,
    required this.reconhecidas,
  });
}

/// Auto-mapeamento por similaridade (spec, seção 7): (1) nome igual a um
/// sinônimo; (2) nome que contém um sinônimo como palavra inteira. O
/// sinônimo mais longo vence; cada coluna vai para um só campo e vice-versa.
Map<CampoImportacao, int> mapearColunas(List<Object?> cabecalho) {
  final candidatos = <({int coluna, CampoImportacao campo, int pontos})>[];

  for (final (coluna, celula) in cabecalho.indexed) {
    final nome = normalizarTexto(celula?.toString() ?? '');
    if (nome.isEmpty || _ehConfundivel(nome)) continue;
    final comEspacos = ' $nome ';

    for (final MapEntry(key: campo, value: nomes) in _sinonimos.entries) {
      for (final sinonimo in nomes) {
        final pontos = nome == sinonimo
            ? 1000 + sinonimo.length
            : comEspacos.contains(' $sinonimo ')
            ? sinonimo.length
            : 0;
        if (pontos > 0) {
          candidatos.add((coluna: coluna, campo: campo, pontos: pontos));
        }
      }
    }
  }

  candidatos.sort((a, b) {
    final porPontos = b.pontos.compareTo(a.pontos);
    return porPontos != 0 ? porPontos : a.coluna.compareTo(b.coluna);
  });

  final resultado = <CampoImportacao, int>{};
  final colunasUsadas = <int>{};
  for (final c in candidatos) {
    if (resultado.containsKey(c.campo) || colunasUsadas.contains(c.coluna)) {
      continue;
    }
    resultado[c.campo] = c.coluna;
    colunasUsadas.add(c.coluna);
  }
  return resultado;
}

bool _ehConfundivel(String nome) =>
    _naoConfundir.any((n) => ' $nome '.contains(' $n '));

/// Procura o cabeçalho entre as primeiras linhas não vazias: a primeira que
/// tem as três colunas obrigatórias. Sem nenhuma, [PlanilhaInvalida] dizendo
/// quais faltam (na linha que chegou mais perto).
CabecalhoImportacao localizarCabecalho(List<List<Object?>> linhas) {
  Set<CampoImportacao> faltandoNaMelhor = {
    for (final c in CampoImportacao.values)
      if (c.obrigatorio) c,
  };
  var procuradas = 0;

  for (final (indice, linha) in linhas.indexed) {
    if (linhaVazia(linha)) continue;
    if (procuradas++ == _linhasProcuradasNoTopo) break;

    final mapa = mapearColunas(linha);
    final faltando = {
      for (final c in CampoImportacao.values)
        if (c.obrigatorio && !mapa.containsKey(c)) c,
    };
    if (faltando.isEmpty) {
      return CabecalhoImportacao(
        indiceLinha: indice,
        colunaDoCampo: mapa,
        reconhecidas: [
          for (final campo in CampoImportacao.values)
            if (mapa[campo] case final coluna?)
              ColunaReconhecida(linha[coluna].toString().trim(), campo),
        ],
      );
    }
    if (faltando.length < faltandoNaMelhor.length) faltandoNaMelhor = faltando;
  }

  if (procuradas == 0) {
    throw const PlanilhaInvalida('A planilha está vazia.');
  }
  final nomes = [for (final c in faltandoNaMelhor) c.rotulo];
  final lista = nomes.length == 1
      ? 'a coluna ${nomes.single}'
      : 'as colunas ${nomes.sublist(0, nomes.length - 1).join(', ')} '
            'e ${nomes.last}';
  throw PlanilhaInvalida(
    'Não encontramos $lista. Use os nomes da planilha modelo.',
  );
}

/// Linha sem nenhuma célula preenchida.
bool linhaVazia(List<Object?> linha) =>
    linha.every((c) => c == null || (c is String && c.trim().isEmpty));
