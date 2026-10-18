import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/utils/meta_economia_utils.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/definir_meta_sheet.dart';

class MetaEconomiaSection extends StatelessWidget {
  final MetaEconomia? meta;
  final double economiaAtual;
  final Future<void> Function(double valorMeta, int percentualAlerta, String nome) onSalvarMeta;

  const MetaEconomiaSection({
    super.key,
    required this.meta,
    required this.economiaAtual,
    required this.onSalvarMeta,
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
      child: meta == null ? _buildSemMeta(context) : _buildComMeta(context),
    );
  }

  Widget _buildSemMeta(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Meta de Economia',
          style: AppTypography.title.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Defina uma meta mensal para acompanhar sua economia.',
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _abrirSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Definir Meta do Mês'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComMeta(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final metaAtual = meta!;
    final metricas = MetaEconomiaUtils.calcularMetricas(
      valorMeta: metaAtual.valorMeta,
      economiaAtual: economiaAtual,
    );
    final status = metaAtual.statusAlerta(economiaAtual);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              metaAtual.nome,
              style: AppTypography.title.copyWith(fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => _abrirSheet(context),
              child: const Text('Editar'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${fmt.format(economiaAtual)} / ${fmt.format(metaAtual.valorMeta)}',
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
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
          const _AlertaRow(icon: '🎯', texto: 'Meta atingida! Parabéns!', color: AppColors.secondary),
        ] else if (status == MetaStatus.alerta) ...[
          const SizedBox(height: 8),
          _AlertaRow(
            icon: '⚠️',
            texto: 'Faltam ${fmt.format(metricas.valorFaltante)} para a meta',
            color: Colors.orange,
          ),
        ],
      ],
    );
  }

  Color _progressColor(MetaStatus status) => switch (status) {
    MetaStatus.atingida => AppColors.secondary,
    MetaStatus.alerta => Colors.orange,
    MetaStatus.noCaminho => AppColors.primary,
  };

  void _abrirSheet(BuildContext context) {
    context.showAppBottomSheet<void>(
      title: meta != null ? 'Editar Meta' : 'Definir Meta',
      child: DefinirMetaSheet(
        valorMetaAtual: meta?.valorMeta,
        percentualAlertaAtual: meta?.percentualAlerta,
        nomeAtual: meta?.nome,
        onSalvar: onSalvarMeta,
      ),
    );
  }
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
