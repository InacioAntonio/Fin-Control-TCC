import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/utils/meta_economia_utils.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

/// Lista as metas de economia do mês. Cada meta é independente e comparada com
/// a economia total do mês. Widget puro: criação, edição e exclusão são
/// delegadas à página por callbacks.
class MetaEconomiaSection extends StatelessWidget {
  final List<MetaEconomia> metas;
  final double economiaAtual;
  final VoidCallback onNova;
  final ValueChanged<MetaEconomia> onEditar;
  final ValueChanged<MetaEconomia> onExcluir;

  const MetaEconomiaSection({
    super.key,
    required this.metas,
    required this.economiaAtual,
    required this.onNova,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Metas de Economia',
                  style: AppTypography.title.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onNova,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Nova meta'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (metas.isEmpty)
            const ClinicalEmptyState(
              message:
                  'Nenhuma meta neste mês. Crie uma para acompanhar sua economia.',
              icon: Icons.savings_outlined,
            )
          else
            for (var i = 0; i < metas.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _MetaCard(
                meta: metas[i],
                economiaAtual: economiaAtual,
                onEditar: () => onEditar(metas[i]),
                onExcluir: () => onExcluir(metas[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _MetaCard extends StatelessWidget {
  final MetaEconomia meta;
  final double economiaAtual;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;

  const _MetaCard({
    required this.meta,
    required this.economiaAtual,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final metricas = MetaEconomiaUtils.calcularMetricas(
      valorMeta: meta.valorMeta,
      economiaAtual: economiaAtual,
    );
    final status = meta.statusAlerta(economiaAtual);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  meta.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Editar meta',
                onPressed: onEditar,
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: AppColors.primary,
              ),
              IconButton(
                tooltip: 'Excluir meta',
                onPressed: onExcluir,
                icon: const Icon(Icons.delete_outline, size: 20),
                color: AppColors.error,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${fmt.format(economiaAtual)} / ${fmt.format(meta.valorMeta)}',
                  style: AppTypography.body.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: metricas.progresso,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: AppColors.outlineVariant,
                  valueColor: AlwaysStoppedAnimation(_progressColor(status)),
                ),
                const SizedBox(height: 8),
                Text(
                  '${metricas.percentual.toStringAsFixed(0)}%',
                  style: AppTypography.label.copyWith(
                    color: _progressColor(status),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (status == MetaStatus.atingida) ...[
                  const SizedBox(height: 8),
                  const _AlertaRow(
                    icon: '🎯',
                    texto: 'Meta atingida! Parabéns!',
                    color: AppColors.secondary,
                  ),
                ] else if (status == MetaStatus.alerta) ...[
                  const SizedBox(height: 8),
                  _AlertaRow(
                    icon: '⚠️',
                    texto:
                        'Faltam ${fmt.format(metricas.valorFaltante)} para a meta',
                    color: Colors.orange,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _progressColor(MetaStatus status) => switch (status) {
    MetaStatus.atingida => AppColors.secondary,
    MetaStatus.alerta => Colors.orange,
    MetaStatus.noCaminho => AppColors.primary,
  };
}

class _AlertaRow extends StatelessWidget {
  final String icon;
  final String texto;
  final Color color;

  const _AlertaRow({
    required this.icon,
    required this.texto,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
