import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/presentation/providers/exportacao_providers.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/exportar_filtros_campos.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  FiltroStatusPlantao _status = FiltroStatusPlantao.todos;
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

  DateTime _somar(DateTime mes, int meses) =>
      DateTime(mes.year, mes.month + meses);

  FiltroExportacao get _filtro => FiltroExportacao(
    relatorio: _relatorio,
    mesInicial: _de,
    mesFinal: _ate,
    formato: _relatorio.aceitaCsv ? _formato : FormatoArquivo.xlsx,
    servicos: Map.of(_servicos),
    status: _status,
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
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Planilha gerada: ${arquivo.nome}. '
              'O envio pelo celular chega na próxima etapa.',
            ),
          ),
        );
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
                  onAnterior: () => setState(() => _de = _somar(_de, -1)),
                  onProximo: _de.isBefore(_ate)
                      ? () => setState(() => _de = _somar(_de, 1))
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SeletorMesCampo(
                  rotulo: 'Até',
                  mes: rotuloMesAbreviado(_ate),
                  onAnterior: _ate.isAfter(_de)
                      ? () => setState(() => _ate = _somar(_ate, -1))
                      : null,
                  onProximo: () => setState(() => _ate = _somar(_ate, 1)),
                ),
              ),
            ],
          ),
        ),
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

  Widget _servicosCampo() => ref
      .watch(tiposServicoProvider)
      .when(
        loading: () => const LinearProgressIndicator(minHeight: 2),
        error: (_, _) => Text(
          'Não foi possível carregar os serviços. A planilha sai com todos.',
          style: AppTypography.bodySm.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        data: (tipos) => ChipsSelecao(
          opcoes: [for (final t in tipos) (t.id, t.nome)],
          selecionados: _servicos.keys.toSet(),
          onTodos: () => setState(_servicos.clear),
          onAlternar: (id) => setState(() {
            if (_servicos.remove(id) == null) {
              _servicos[id] = tipos.firstWhere((t) => t.id == id).nome;
            }
          }),
        ),
      );
}
