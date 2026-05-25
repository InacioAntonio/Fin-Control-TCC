import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_despesas_entity.dart';

class TabelaItensSection extends StatelessWidget {
  final RelatorioDespesasEntity relatorio;

  const TabelaItensSection({super.key, required this.relatorio});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    );
    final dateFormat = DateFormat('dd/MM');

    if (relatorio.itens.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detalhamento de Despesas',
          style: AppTypography.title.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: relatorio.itens.length,
            separatorBuilder: (_, _) => Divider(
              height: 1,
              color: AppColors.outline.withValues(alpha: 0.2),
              indent: 16,
              endIndent: 16,
            ),
            itemBuilder: (context, index) {
              final item = relatorio.itens[index];
              return ListTile(
                dense: true,
                title: Text(
                  item.descricao,
                  style: AppTypography.body.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                subtitle: Text(
                  '${item.categoria} • ${dateFormat.format(item.data)}',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                trailing: Text(
                  currencyFormat.format(item.valor),
                  style: AppTypography.body.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
