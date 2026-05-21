import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';

class ResumoCardsSection extends StatelessWidget {
  final ResumoFinanceiroEntity resumo;

  const ResumoCardsSection({super.key, required this.resumo});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMainCard(currencyFormat),
        const SizedBox(height: 16),
        _buildSecondaryCards(currencyFormat),
      ],
    );
  }

  Widget _buildMainCard(NumberFormat format) {
    final isPositive = resumo.totalPendente >= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPositive
              ? [AppColors.gradStart, AppColors.gradEnd]
              : [AppColors.error, AppColors.error.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (isPositive ? AppColors.gradStart : AppColors.error)
                .withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo do Mês',
            style: AppTypography.label.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            format.format(resumo.totalPendente),
            style: AppTypography.headline.copyWith(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (resumo.categoriaMaiorDespesa != null) ...[
            const SizedBox(height: 12),
            Text(
              'Maior gasto: ${resumo.categoriaMaiorDespesa} (${format.format(resumo.valorMaiorDespesa ?? 0)})',
              style: AppTypography.label.copyWith(
                color: AppColors.onPrimary.withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSecondaryCards(NumberFormat format) {
    return Row(
      children: [
        Expanded(
          child: _buildInfoCard(
            'Plantões',
            resumo.quantidadePlantoes.toString(),
            format.format(resumo.totalPlantoesMes),
            Icons.work_outline,
            AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildInfoCard(
            'Despesas',
            resumo.quantidadeDespesas.toString(),
            format.format(resumo.totalDespesasMes),
            Icons.receipt_long_outlined,
            AppColors.error,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(
    String title,
    String count,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTypography.label.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: AppTypography.headlineSm.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
          Text(
            '$count registros',
            style: AppTypography.label.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
