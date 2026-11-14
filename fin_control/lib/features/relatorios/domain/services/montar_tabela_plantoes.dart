import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';

/// Contrato das colunas do relatório Plantões (spec, seção 8). Também é o
/// modelo da futura importação: mudar aqui exige atualizar as duas pontas.
const colunasPlantoes = [
  'Data',
  'Competência',
  'Serviço (local)',
  'Tipo de plantão',
  'Origem',
  'Horas',
  'Valor esperado',
  'Recebido',
  'Glosa reconhecida',
  'Glosa contestada',
  'Em aberto',
  'Status',
  'Nota fiscal',
  'Observações',
];

/// Uma linha por plantão do período (por competência, RN-01), filtrada por
/// serviço e status (RN-03), em ordem de data. O Total soma as colunas
/// exibidas, sem os cancelados (RN-06).
TabelaExportacao montarTabelaPlantoes(
  Iterable<Servico> plantoes,
  FiltroExportacao filtro,
) {
  final selecionados =
      plantoes
          .where(
            (p) =>
                _noPeriodo(p, filtro) &&
                _doServico(p, filtro) &&
                _doStatus(p, filtro.status),
          )
          .toList()
        ..sort((a, b) {
          final porData = a.data.compareTo(b.data);
          return porData != 0 ? porData : a.tipo.nome.compareTo(b.tipo.nome);
        });

  return TabelaExportacao(
    nome: TipoRelatorio.plantoes.label,
    colunas: colunasPlantoes,
    linhas: [for (final p in selecionados) _linha(p)],
    total: _total(selecionados),
  );
}

bool _noPeriodo(Servico p, FiltroExportacao f) {
  final mes = p.mesReferencia;
  return !mes.isBefore(f.mesInicial) && !mes.isAfter(f.mesFinal);
}

bool _doServico(Servico p, FiltroExportacao f) =>
    f.servicos.isEmpty || f.servicos.containsKey(p.tipo.id);

bool _doStatus(Servico p, FiltroStatusPlantao status) => switch (status) {
  FiltroStatusPlantao.todos => true,
  FiltroStatusPlantao.aReceber => p.aReceber,
  FiltroStatusPlantao.recebidos => p.foiRecebido,
  FiltroStatusPlantao.divergentes => p.status == StatusServico.divergente,
};

List<CelulaExportacao> _linha(Servico p) => [
  CelulaData(p.data.isUtc ? p.data.toLocal() : p.data),
  CelulaCompetencia(p.mesReferencia),
  CelulaExportacao.texto(p.tipo.nome),
  CelulaExportacao.texto(p.tipoPlantao?.label),
  CelulaExportacao.texto(p.origemPlantao?.label),
  CelulaNumero(p.quantidade),
  CelulaMoeda(p.valorEsperado),
  CelulaMoeda(p.valorRecebidoReal),
  CelulaMoeda(p.glosa),
  CelulaMoeda(p.glosaContestada),
  CelulaMoeda(p.saldoAberto),
  CelulaTexto(p.status.label),
  CelulaExportacao.texto(p.notaFiscal),
  CelulaExportacao.texto(p.observacoes),
];

List<CelulaExportacao> _total(List<Servico> plantoes) {
  final validos = plantoes
      .where((p) => p.status != StatusServico.cancelado)
      .toList();
  double soma(double Function(Servico) campo) =>
      validos.fold(0.0, (total, p) => total + campo(p));
  const vazia = CelulaVazia();

  return [
    CelulaTexto(
      validos.length == plantoes.length ? 'Total' : 'Total (sem cancelados)',
    ),
    vazia,
    vazia,
    vazia,
    vazia,
    CelulaNumero((soma((p) => p.quantidade) * 100).round() / 100),
    CelulaMoeda(soma((p) => p.valorEsperado)),
    CelulaMoeda(soma((p) => p.valorRecebidoReal)),
    CelulaMoeda(soma((p) => p.glosa)),
    CelulaMoeda(soma((p) => p.glosaContestada)),
    CelulaMoeda(soma((p) => p.saldoAberto)),
    vazia,
    vazia,
    vazia,
  ];
}
