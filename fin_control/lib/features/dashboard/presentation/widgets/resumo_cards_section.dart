import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';

class ResumoCardsSection extends StatelessWidget {
  final ResumoFinanceiroEntity resumo;

  /// Mês a que o resumo se refere (os cards dizem o período, docs/RULES.md R1).
  final DateTime mes;

  const ResumoCardsSection({
    super.key,
    required this.resumo,
    required this.mes,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSaldoMesCard(currencyFormat),
        const SizedBox(height: 12),
        _buildSaldoPendenteCard(currencyFormat),
        const SizedBox(height: 16),
        _buildSecondaryCards(currencyFormat),
      ],
    );
  }

  Widget _buildSaldoMesCard(NumberFormat format) {
    final isPositive = resumo.saldoMes >= 0;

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
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white70,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Saldo de ${DateFormat('MMMM', 'pt_BR').format(mes)}',
                style: AppTypography.label.copyWith(
                  color: AppColors.onPrimary.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            format.format(resumo.saldoMes),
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

  Widget _buildSaldoPendenteCard(NumberFormat format) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.tertiary.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.tertiary.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.hourglass_empty,
                color: AppColors.tertiary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Saldo pendente (a receber)',
                style: AppTypography.label.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            format.format(resumo.saldoPendente),
            style: AppTypography.headline.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${resumo.quantidadePendentes} plantões a receber',
            style: AppTypography.label.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecondaryCards(NumberFormat format) {
    final nomeMes = DateFormat('MMMM', 'pt_BR').format(mes);
    final qtdPlantoes = resumo.quantidadePlantoes;
    final qtdDespesas = resumo.quantidadeDespesas;

    // IntrinsicHeight + stretch: os dois cards sempre com a mesma altura.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildInfoCard(
              'Plantões',
              qtdPlantoes == 1
                  ? '1 previsto em $nomeMes'
                  : '$qtdPlantoes previstos em $nomeMes',
              format.format(resumo.totalPlantoesMes),
              Icons.work_outline,
              AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildInfoCard(
              'Despesas',
              qtdDespesas == 1 ? '1 em $nomeMes' : '$qtdDespesas em $nomeMes',
              format.format(resumo.totalDespesasMes),
              Icons.receipt_long_outlined,
              AppColors.error,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    String title,
    String subtitle,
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
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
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
            subtitle,
            style: AppTypography.label.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
