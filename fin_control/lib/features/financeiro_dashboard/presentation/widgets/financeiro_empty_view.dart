import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class FinanceiroEmptyView extends StatelessWidget {
  final int mes;
  final int ano;

  const FinanceiroEmptyView({super.key, required this.mes, required this.ano});

  @override
  Widget build(BuildContext context) {
    final nomeMes = DateFormat('MMMM', 'pt_BR').format(DateTime(ano, mes));
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bar_chart_outlined,
              size: 72,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Nenhum lançamento em $nomeMes',
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Registre plantões ou despesas para ver o resumo.',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
