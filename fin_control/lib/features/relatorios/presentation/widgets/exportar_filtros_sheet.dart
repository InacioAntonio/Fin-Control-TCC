import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/presentation/providers/exportacao_providers.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/exportar_filtros_campos.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/seletor_mes_dialog.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

/// Folha de filtros de um relatório (spec, seção 10). Casca Consumer (exceção
/// da Lei 1): lê os serviços e o estado da exportação; os campos são puros.
/// O `setState` aqui guarda só as escolhas do formulário (síncrono, Lei 3).
class ExportarFiltrosSheet extends ConsumerStatefulWidget {
  final TipoRelatorio relatorio;
  final DateTime mesPadrao;

  const ExportarFiltrosSheet({
    super.key,
    required this.relatorio,
    required this.mesPadrao,
  });

  @override
  ConsumerState<ExportarFiltrosSheet> createState() =>
      _ExportarFiltrosSheetState();
}

class _ExportarFiltrosSheetState extends ConsumerState<ExportarFiltrosSheet> {
  late DateTime _de;
  late DateTime _ate;
  final Map<String, String> _servicos = {};
  final Map<String, String> _categorias = {};
  FiltroStatusPlantao _status = FiltroStatusPlantao.todos;
  bool _soComGlosa = false;
  FormatoArquivo _formato = FormatoArquivo.xlsx;

  TipoRelatorio get _relatorio => widget.relatorio;
  bool get _usaServicos =>
      _relatorio == TipoRelatorio.plantoes ||
      _relatorio == TipoRelatorio.pagamentos;

  @override
  void initState() {
    super.initState();
    _de = DateTime(widget.mesPadrao.year, widget.mesPadrao.month);
    _ate = _de;
  }

  /// O calendário já bloqueia o que deixaria o "até" antes do "de".
  Future<void> _escolherMes({required bool inicial}) async {
    final escolhido = await mostrarSeletorMes(
      context,
      titulo: inicial ? 'De qual mês?' : 'Até qual mês?',
      selecionado: inicial ? _de : _ate,
      primeiroMes: inicial ? null : _de,
      ultimoMes: inicial ? _ate : null,
    );
    if (escolhido == null || !mounted) return;
    setState(() => inicial ? _de = escolhido : _ate = escolhido);
  }

  FiltroExportacao get _filtro => FiltroExportacao(
    relatorio: _relatorio,
    mesInicial: _de,
    mesFinal: _ate,
    formato: _relatorio.aceitaCsv ? _formato : FormatoArquivo.xlsx,
    servicos: Map.of(_servicos),
    status: _status,
    soComGlosa: _soComGlosa,
    categorias: Map.of(_categorias),
  );

  @override
  Widget build(BuildContext context) {
    final exportacao = ref.watch(exportarRelatorioProvider);

    ref.listen(exportarRelatorioProvider, (anterior, atual) {
      final arquivo = atual.value;
      if (anterior?.isLoading == true && atual.hasValue && arquivo != null) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        // Provisório até a fase 9 (compartilhar).
        messenger.mostrarSucesso('Planilha gerada: ${arquivo.nome}');
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SecaoFiltro(
          titulo: 'Período',
          child: Row(
            children: [
              Expanded(
                child: SeletorMesCampo(
                  rotulo: 'De',
                  mes: rotuloMesAbreviado(_de),
                  onTap: () => _escolherMes(inicial: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SeletorMesCampo(
                  rotulo: 'Até',
                  mes: rotuloMesAbreviado(_ate),
                  onTap: () => _escolherMes(inicial: false),
                ),
              ),
            ],
          ),
        ),
        if (_relatorio == TipoRelatorio.completo) ...[
          const SizedBox(height: 12),
          Text(
            'O arquivo abre na aba Balanço. Plantões, Pagamentos, Por serviço '
            'e Despesas estão nas outras abas, embaixo da planilha.',
            style: AppTypography.bodySm.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
        if (_usaServicos) ...[
          const SizedBox(height: 24),
          SecaoFiltro(titulo: 'Serviços', child: _servicosCampo()),
        ],
        if (_relatorio == TipoRelatorio.plantoes) ...[
          const SizedBox(height: 24),
          SecaoFiltro(
            titulo: 'Status',
            child: SegmentadoTonal<FiltroStatusPlantao>(
              opcoes: {for (final s in FiltroStatusPlantao.values) s: s.label},
              selecionado: _status,
              onChanged: (s) => setState(() => _status = s),
            ),
          ),
        ],
        if (_relatorio == TipoRelatorio.pagamentos) ...[
          const SizedBox(height: 24),
          SecaoFiltro(
            titulo: 'Glosa',
            child: SegmentadoTonal<bool>(
              opcoes: const {false: 'Todos', true: 'Só com glosa'},
              selecionado: _soComGlosa,
              onChanged: (v) => setState(() => _soComGlosa = v),
            ),
          ),
        ],
        if (_relatorio == TipoRelatorio.despesas) ...[
          const SizedBox(height: 24),
          SecaoFiltro(
            titulo: 'Categorias',
            child: _chipsCampo(
              ref
                  .watch(categoriasDespesaProvider)
                  // Um chip por nome: a mesma categoria pode existir no
                  // sistema e como cópia do usuário (o filtro usa o nome).
                  .whenData(
                    (cs) => [
                      for (final nome in {for (final c in cs) c.nome})
                        (nome, nome),
                    ],
                  ),
              _categorias,
              'Não foi possível carregar as categorias. A planilha sai com '
              'todas.',
            ),
          ),
        ],
        if (_relatorio.aceitaCsv) ...[
          const SizedBox(height: 24),
          SecaoFiltro(
            titulo: 'Formato',
            child: FormatoOpcoes<FormatoArquivo>(
              opcoes: const [
                (
                  FormatoArquivo.xlsx,
                  'Excel (.xlsx)',
                  'Recomendado',
                  Icons.table_chart_outlined,
                ),
                (
                  FormatoArquivo.csv,
                  'CSV',
                  'Texto separado',
                  Icons.description_outlined,
                ),
              ],
              selecionado: _formato,
              onChanged: (f) => setState(() => _formato = f),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'CSV abre em qualquer planilha. Excel mantém valores e datas '
            'formatados.',
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
        if (exportacao.hasError && !exportacao.isLoading) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              mensagemAmigavel(exportacao.error!),
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onErrorContainer,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        FormSaveButton(
          label: 'Gerar planilha',
          isSaving: exportacao.isLoading,
          onPressed: () =>
              ref.read(exportarRelatorioProvider.notifier).exportar(_filtro),
        ),
      ],
    );
  }

  Widget _servicosCampo() => _chipsCampo(
    ref
        .watch(tiposServicoProvider)
        .whenData((ts) => [for (final t in ts) (t.id, t.nome)]),
    _servicos,
    'Não foi possível carregar os serviços. A planilha sai com todos.',
  );

  /// Chips de seleção múltipla (id → nome) com loading e erro. Se a lista não
  /// carregar, a exportação segue com "todos".
  Widget _chipsCampo(
    AsyncValue<List<(String, String)>> opcoes,
    Map<String, String> escolhidos,
    String mensagemErro,
  ) => opcoes.when(
    loading: () => const LinearProgressIndicator(minHeight: 2),
    error: (_, _) => Text(
      mensagemErro,
      style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
    ),
    data: (lista) => ChipsSelecao(
      opcoes: lista,
      selecionados: escolhidos.keys.toSet(),
      onTodos: () => setState(escolhidos.clear),
      onAlternar: (id) => setState(() {
        if (escolhidos.remove(id) == null) {
          escolhidos[id] = lista.firstWhere((o) => o.$1 == id).$2;
        }
      }),
    ),
  );
}
