import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/soma_plantoes.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';

/// Contrato das colunas do relatório Por serviço (spec, seção 8).
const colunasPorServico = [
  'Serviço (local)',
  'Plantões',
  'Horas',
  'Previsto',
  'Recebido',
  'Glosa reconhecida',
  'Glosa contestada',
  'Em aberto',
];

/// Uma linha por serviço (local) com plantões no período (por competência),
/// do maior previsto para o menor. Cada linha é [SomaPlantoes] dos plantões
/// daquele serviço, sem cancelados: a soma das linhas é o Total do relatório
/// Plantões no mesmo período.
TabelaExportacao montarTabelaPorServico(
  Iterable<Servico> plantoes,
  FiltroExportacao filtro,
) {
  final noPeriodo = plantoes
      .where(
        (p) =>
            p.status != StatusServico.cancelado &&
            filtro.contemMes(p.mesReferencia),
      )
      .toList();

  final porServico = <String, List<Servico>>{};
  for (final p in noPeriodo) {
    porServico.putIfAbsent(p.tipo.id, () => []).add(p);
  }

  final linhas =
      [
        for (final grupo in porServico.values)
          (grupo.first.tipo.nome, SomaPlantoes.calcular(grupo)),
      ]..sort((a, b) {
        final porPrevisto = b.$2.previsto.compareTo(a.$2.previsto);
        return porPrevisto != 0 ? porPrevisto : a.$1.compareTo(b.$1);
      });

  return TabelaExportacao(
    nome: TipoRelatorio.porServico.label,
    colunas: colunasPorServico,
    linhas: [
      for (final (nome, soma) in linhas)
        _celulas(CelulaExportacao.texto(nome), soma),
    ],
    total: _celulas(
      const CelulaTexto('Total'),
      SomaPlantoes.calcular(noPeriodo),
    ),
  );
}

List<CelulaExportacao> _celulas(CelulaExportacao rotulo, SomaPlantoes s) => [
  rotulo,
  CelulaNumero(s.quantidade),
  CelulaNumero(s.horas),
  CelulaMoeda(s.previsto),
  CelulaMoeda(s.recebido),
  CelulaMoeda(s.glosaReconhecida),
  CelulaMoeda(s.glosaContestada),
  CelulaMoeda(s.emAberto),
];
