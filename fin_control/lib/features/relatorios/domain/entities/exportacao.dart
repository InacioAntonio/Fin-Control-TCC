/// Relatórios do catálogo de exportação (spec 2026-11-14, seção 6).
enum TipoRelatorio {
  plantoes('Plantões', 'plantoes'),
  pagamentos('Pagamentos e glosas', 'pagamentos'),
  porServico('Por serviço', 'por_servico'),
  despesas('Despesas', 'despesas'),
  balanco('Balanço mensal', 'balanco'),
  completo('Completo', 'completo');

  final String label;

  /// Usado no nome do arquivo: sem acento nem espaço.
  final String slug;

  const TipoRelatorio(this.label, this.slug);

  /// O Completo tem várias abas; CSV não suporta abas.
  bool get aceitaCsv => this != TipoRelatorio.completo;
}

enum FormatoArquivo {
  xlsx('xlsx'),
  csv('csv');

  final String extensao;
  const FormatoArquivo(this.extensao);
}

/// Filtro de status do relatório Plantões (RN-03).
enum FiltroStatusPlantao {
  todos('Todos'),
  aReceber('A receber'),
  recebidos('Recebidos'),
  divergentes('Divergentes');

  final String label;
  const FiltroStatusPlantao(this.label);
}

/// O que o médico escolheu na folha de exportação.
class FiltroExportacao {
  final TipoRelatorio relatorio;

  /// Competências inicial e final (sempre dia 1).
  final DateTime mesInicial;
  final DateTime mesFinal;
  final FormatoArquivo formato;

  /// `TipoServico` escolhidos (id → nome); vazio = todos. Vale para Plantões
  /// e Pagamentos. O nome vai para o rodapé.
  final Map<String, String> servicos;

  /// Só Plantões.
  final FiltroStatusPlantao status;

  /// Só Pagamentos.
  final bool soComGlosa;

  /// Categorias escolhidas (chave → nome); vazio = todas. Só Despesas. O
  /// filtro compara pelo nome (ver `montarTabelaDespesas`).
  final Map<String, String> categorias;

  FiltroExportacao({
    required this.relatorio,
    required DateTime mesInicial,
    required DateTime mesFinal,
    required this.formato,
    this.servicos = const {},
    this.status = FiltroStatusPlantao.todos,
    this.soComGlosa = false,
    this.categorias = const {},
  }) : mesInicial = DateTime(mesInicial.year, mesInicial.month),
       mesFinal = DateTime(mesFinal.year, mesFinal.month);

  /// Competências do intervalo, em ordem. Vazio se o período estiver invertido.
  List<DateTime> get meses => [
    for (
      var m = mesInicial;
      !m.isAfter(mesFinal);
      m = DateTime(m.year, m.month + 1)
    )
      m,
  ];

  /// O mês de [data] (dia e hora ignorados; UTC vira local) está no período?
  bool contemMes(DateTime data) {
    final local = data.isUtc ? data.toLocal() : data;
    final mes = DateTime(local.year, local.month);
    return !mes.isBefore(mesInicial) && !mes.isAfter(mesFinal);
  }

  /// Mensagem de erro para o usuário, ou `null` se o filtro é válido.
  String? validar() {
    if (mesFinal.isBefore(mesInicial)) {
      return 'O mês final não pode ser antes do inicial.';
    }
    if (formato == FormatoArquivo.csv && !relatorio.aceitaCsv) {
      return 'O relatório Completo só pode ser exportado em Excel (.xlsx).';
    }
    return null;
  }
}

/// `fincontrol_<relatorio>_<aaaa-mm>[_a_<aaaa-mm>].<ext>` (RF-09).
String nomeArquivo(FiltroExportacao f) {
  final inicio = _anoMes(f.mesInicial);
  final periodo = f.mesInicial == f.mesFinal
      ? inicio
      : '${inicio}_a_${_anoMes(f.mesFinal)}';
  return 'fincontrol_${f.relatorio.slug}_$periodo.${f.formato.extensao}';
}

/// Linhas do rodapé do .xlsx (RF-10): recorte e momento da geração.
/// Cada relatório descreve só os filtros que ele usa.
List<String> rodapeExportacao(
  FiltroExportacao f, {
  required DateTime geradoEm,
}) {
  final partes = ['Fin-Control', f.relatorio.label, _periodo(f)];

  switch (f.relatorio) {
    case TipoRelatorio.plantoes:
      partes
        ..add(_servicos(f))
        ..add('Status: ${f.status.label}');
    case TipoRelatorio.pagamentos:
      partes.add(_servicos(f));
      if (f.soComGlosa) partes.add('Só com glosa');
    case TipoRelatorio.despesas:
      partes.add(
        f.categorias.isEmpty
            ? 'Todas as categorias'
            : 'Categorias: ${f.categorias.values.join(', ')}',
      );
    case TipoRelatorio.porServico:
    case TipoRelatorio.balanco:
    case TipoRelatorio.completo:
      break;
  }

  return [partes.join(' · '), 'Gerado em ${_dataHora(geradoEm)}'];
}

const _mesesAbreviados = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

String _anoMes(DateTime m) => '${m.year}-${_doisDigitos(m.month)}';

/// `out/2026`: usado no rodapé e nos seletores de mês da exportação.
String rotuloMesAbreviado(DateTime m) =>
    '${_mesesAbreviados[m.month - 1]}/${m.year}';

String _periodo(FiltroExportacao f) => f.mesInicial == f.mesFinal
    ? rotuloMesAbreviado(f.mesInicial)
    : '${rotuloMesAbreviado(f.mesInicial)} a ${rotuloMesAbreviado(f.mesFinal)}';

String _servicos(FiltroExportacao f) => f.servicos.isEmpty
    ? 'Todos os serviços'
    : 'Serviços: ${f.servicos.values.join(', ')}';

String _dataHora(DateTime d) =>
    '${_doisDigitos(d.day)}/${_doisDigitos(d.month)}/${d.year} '
    '${_doisDigitos(d.hour)}:${_doisDigitos(d.minute)}';
