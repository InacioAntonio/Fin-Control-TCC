import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

/// Campo do plantão que uma coluna da planilha pode preencher. Os rótulos são
/// os nomes das colunas do relatório Plantões exportado (`colunasPlantoes`):
/// o arquivo exportado volta sem ajuste (spec da importação, seção 7).
enum CampoImportacao {
  data('Data', obrigatorio: true),
  competencia('Competência'),
  servico('Serviço (local)', obrigatorio: true),
  tipoPlantao('Tipo de plantão'),
  origem('Origem'),
  horas('Horas'),
  valorEsperado('Valor esperado', obrigatorio: true),
  recebido('Recebido'),
  glosaReconhecida('Glosa reconhecida'),
  glosaContestada('Glosa contestada'),
  status('Status'),
  notaFiscal('Nota fiscal'),
  observacoes('Observações');

  final String rotulo;
  final bool obrigatorio;

  const CampoImportacao(this.rotulo, {this.obrigatorio = false});
}

/// Arquivo escolhido pelo médico (nome com extensão e conteúdo).
class ArquivoPlanilha {
  final String nome;
  final List<int> bytes;

  const ArquivoPlanilha({required this.nome, required this.bytes});
}

/// O arquivo não pode ser importado (RF-09). [mensagem] já está pronta para
/// a tela; o `toString` segue o padrão de `mensagemAmigavel`.
class PlanilhaInvalida implements Exception {
  final String mensagem;
  const PlanilhaInvalida(this.mensagem);

  @override
  String toString() => 'Exception: $mensagem';
}

/// Coluna da planilha que o auto-mapeamento reconheceu.
class ColunaReconhecida {
  final String titulo;
  final CampoImportacao campo;

  const ColunaReconhecida(this.titulo, this.campo);

  /// O nome na planilha é diferente do nome do app ("Hospital" → Serviço).
  bool get foiRenomeada => titulo.trim() != campo.rotulo;
}

enum SituacaoLinha { nova, duplicada, erro }

/// Uma linha da planilha já interpretada (RN-01..RN-10).
class LinhaImportacao {
  /// Número da linha na planilha, como o médico vê no Excel (1 = primeira).
  final int numero;
  final DateTime? data;

  /// Nome do serviço (local) como veio na planilha.
  final String servico;

  /// Serviço já cadastrado com esse nome; `null` = será criado (RN-04).
  final TipoServico? servicoExistente;
  final double? valorEsperado;
  final double horas;
  final double recebido;
  final double glosaReconhecida;
  final double glosaContestada;

  /// Mês de competência informado; `null` = mês da data (RN-03).
  final DateTime? competencia;
  final TipoPlantao? tipoPlantao;
  final OrigemPlantao? origem;
  final bool cancelado;
  final String? notaFiscal;
  final String? observacoes;
  final SituacaoLinha situacao;
  final List<String> erros;
  final List<String> avisos;

  const LinhaImportacao({
    required this.numero,
    this.data,
    this.servico = '',
    this.servicoExistente,
    this.valorEsperado,
    this.horas = 12,
    this.recebido = 0,
    this.glosaReconhecida = 0,
    this.glosaContestada = 0,
    this.competencia,
    this.tipoPlantao,
    this.origem,
    this.cancelado = false,
    this.notaFiscal,
    this.observacoes,
    required this.situacao,
    this.erros = const [],
    this.avisos = const [],
  });

  /// Valor/hora gravado no plantão (RN-02), em centavos: o banco guarda o
  /// valor/hora com 2 casas.
  double get valorHora => ((valorEsperado ?? 0) / horas * 100).round() / 100;

  /// Valor esperado que o plantão terá depois de gravado (valor/hora ×
  /// horas). Difere da planilha quando a divisão não fecha em centavos.
  double get valorGravado => (valorHora * horas * 100).round() / 100;

  /// A divisão por horas não fecha: o plantão fica com [valorGravado].
  bool get valorArredondado =>
      valorEsperado != null && (valorGravado - valorEsperado!).abs() >= 0.005;

  /// Mês a que o plantão pertence: competência ou mês da data.
  DateTime get mesReferencia {
    final base = competencia ?? data!;
    return DateTime(base.year, base.month);
  }
}

/// Resultado da leitura, antes de gravar qualquer coisa (dry-run, RF-03).
class PreviaImportacao {
  final String nomeArquivo;
  final List<LinhaImportacao> linhas;
  final List<ColunaReconhecida> colunas;

  const PreviaImportacao({
    required this.nomeArquivo,
    required this.linhas,
    required this.colunas,
  });

  int get novas => linhas.where((l) => l.situacao == SituacaoLinha.nova).length;
  int get duplicadas =>
      linhas.where((l) => l.situacao == SituacaoLinha.duplicada).length;
  int get comErro =>
      linhas.where((l) => l.situacao == SituacaoLinha.erro).length;

  /// O que entra se o médico confirmar: as novas e as duplicadas que ele
  /// marcou (pelo [LinhaImportacao.numero]), RF-04/RF-05.
  SelecaoImportacao selecionar(Set<int> duplicadasIncluidas) =>
      SelecaoImportacao._([
        for (final l in linhas)
          if (l.situacao == SituacaoLinha.nova ||
              (l.situacao == SituacaoLinha.duplicada &&
                  duplicadasIncluidas.contains(l.numero)))
            l,
      ], linhas.length);
}

/// As linhas que serão gravadas e o resumo da revisão (RF-03).
class SelecaoImportacao {
  final List<LinhaImportacao> linhas;
  final int _totalDeLinhas;

  const SelecaoImportacao._(this.linhas, this._totalDeLinhas);

  int get quantidade => linhas.length;

  /// Linhas lidas que ficam de fora (erro ou duplicada não marcada).
  int get ficamDeFora => _totalDeLinhas - linhas.length;

  /// Soma do valor que será gravado nos plantões que entram, sem os
  /// cancelados.
  double get somaPrevista => linhas
      .where((l) => !l.cancelado)
      .fold(0.0, (soma, l) => soma + l.valorGravado);

  /// Serviços (locais) que serão criados, na grafia da primeira linha de cada
  /// um, em ordem de aparição (RN-04).
  List<String> get servicosNovos {
    final vistos = <String>{};
    return [
      for (final l in linhas)
        if (l.servicoExistente == null &&
            vistos.add(normalizarNomeServico(l.servico)))
          l.servico.trim(),
    ];
  }
}

/// O que foi gravado ao confirmar (RF-07).
class ResultadoImportacao {
  final int plantoes;
  final int servicosCriados;

  const ResultadoImportacao({
    required this.plantoes,
    required this.servicosCriados,
  });
}

/// Compara nomes de serviço sem maiúsculas, acentos e espaços extras (RN-04).
String normalizarNomeServico(String nome) => normalizarTexto(nome);

/// Minúsculas, sem acento, só letras/dígitos separados por um espaço.
/// "  Serviço (local) " → "servico local".
String normalizarTexto(String texto) {
  final semAcento = texto.toLowerCase().split('').map((c) {
    return _semAcento[c] ?? c;
  }).join();
  return semAcento
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r' +'), ' ');
}

const _semAcento = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ç': 'c', 'ñ': 'n',
};
