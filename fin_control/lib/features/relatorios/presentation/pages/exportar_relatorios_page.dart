import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/presentation/extensions/tipo_relatorio_visual.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/exportar_filtros_sheet.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/relatorio_export_card.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Catálogo de relatórios para exportar (Stitch "Exportar Relatórios").
/// Não lê estado: cada card abre a folha de filtros do seu relatório.
class ExportarRelatoriosPage extends StatelessWidget {
  /// Mês selecionado em Relatórios; vira o período padrão da folha.
  final DateTime mesPadrao;

  const ExportarRelatoriosPage({super.key, required this.mesPadrao});

  void _abrirFiltros(BuildContext context, TipoRelatorio relatorio) =>
      context.showAppBottomSheet<void>(
        title: relatorio.label,
        subtitle: relatorio.descricao,
        child: ExportarFiltrosSheet(relatorio: relatorio, mesPadrao: mesPadrao),
      );

  @override
  Widget build(BuildContext context) {
    final periodo = DateFormat('MMMM/yyyy', 'pt_BR').format(mesPadrao);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const ClinicalAppBar(
        title: 'Exportar relatórios',
        showBackButton: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text(
            'Escolha o que você quer levar para a planilha',
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  // Flexible: com fonte grande (acessibilidade) quebra a
                  // linha em vez de estourar a largura.
                  Flexible(
                    child: Text(
                      'Período padrão: $periodo',
                      style: AppTypography.label,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          for (final relatorio in TipoRelatorio.values) ...[
            RelatorioExportCard(
              titulo: relatorio.label,
              descricao: relatorio.descricao,
              icone: relatorio.icone,
              corIcone: relatorio.corIcone,
              formatos: relatorio.formatos,
              destaque: relatorio == TipoRelatorio.completo,
              onTap: relatorio.disponivel
                  ? () => _abrirFiltros(context, relatorio)
                  : null,
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          Text(
            'Os arquivos abrem no Excel e no Google Sheets. Você escolhe o '
            'período e os filtros no próximo passo.',
            textAlign: TextAlign.center,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
