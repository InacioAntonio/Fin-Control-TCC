import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';

/// Contrato das colunas do relatório Pagamentos e glosas (spec, seção 8).
const colunasPagamentos = [
  'Data do pagamento',
  'Competência',
  'Data do plantão',
  'Serviço (local)',
  'Valor recebido',
  'Glosa',
  'Situação da glosa',
  'Motivo da glosa',
  'Nota fiscal',
  'Observações',
];

/// Uma linha por lançamento com competência no período (ADR-0006). O filtro
/// de serviço segue o plantão de cada lançamento (RN-02). [plantoes] serve
/// para achar o plantão (data e serviço) de cada lançamento.
TabelaExportacao montarTabelaPagamentos(
  Iterable<Recebimento> recebimentos,
  Iterable<Servico> plantoes,
  FiltroExportacao filtro,
) {
  final plantaoPorId = {for (final p in plantoes) p.id: p};

  bool doServico(Recebimento r) {
    if (filtro.servicos.isEmpty) return true;
    final tipoId = plantaoPorId[r.servicoId]?.tipo.id;
    return tipoId != null && filtro.servicos.containsKey(tipoId);
  }

  final selecionados =
      recebimentos
          .where(
            (r) =>
                filtro.contemMes(r.competencia) &&
                doServico(r) &&
                (!filtro.soComGlosa || r.temGlosa),
          )
          .toList()
        ..sort(
          (a, b) => (a.dataPagamento ?? a.competencia).compareTo(
            b.dataPagamento ?? b.competencia,
          ),
        );

  double soma(double Function(Recebimento) campo) =>
      selecionados.fold(0.0, (total, r) => total + campo(r));
  const vazia = CelulaVazia();

  return TabelaExportacao(
    nome: 'Pagamentos',
    colunas: colunasPagamentos,
    linhas: [
      for (final r in selecionados) _linha(r, plantaoPorId[r.servicoId]),
    ],
    total: [
      const CelulaTexto('Total'),
      vazia,
      vazia,
      vazia,
      CelulaMoeda(soma((r) => r.valorRecebido)),
      CelulaMoeda(soma((r) => r.valorGlosa)),
      vazia,
      vazia,
      vazia,
      vazia,
    ],
  );
}

List<CelulaExportacao> _linha(Recebimento r, Servico? plantao) => [
  r.dataPagamento == null
      ? const CelulaVazia()
      : CelulaData(_local(r.dataPagamento!)),
  CelulaCompetencia(_local(r.competencia)),
  plantao == null ? const CelulaVazia() : CelulaData(_local(plantao.data)),
  CelulaExportacao.texto(plantao?.tipo.nome ?? r.tipoServicoNome),
  CelulaMoeda(r.valorRecebido),
  CelulaMoeda(r.valorGlosa),
  CelulaExportacao.texto(switch (r.situacaoGlosa) {
    _ when !r.temGlosa => null,
    SituacaoGlosa.reconhecida => 'Reconhecida',
    SituacaoGlosa.contestada => 'Contestada',
    null => null,
  }),
  CelulaExportacao.texto(r.motivoGlosa),
  CelulaExportacao.texto(r.notaFiscal),
  CelulaExportacao.texto(r.observacoes),
];

DateTime _local(DateTime d) => d.isUtc ? d.toLocal() : d;
