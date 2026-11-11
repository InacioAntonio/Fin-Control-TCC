import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_despesas_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_plantoes_entity.dart';

class ResumoCardsSection extends StatelessWidget {
  final RelatorioDespesasEntity relatorioDespesas;
  final RelatorioPlantoesEntity relatorioPlantoes;

  /// Saldo já calculado no domínio (ADR-0005; docs/RULES.md R3).
  final double saldo;

  /// Mês selecionado (os cards dizem o período, docs/RULES.md R1).
  final DateTime mes;

  const ResumoCardsSection({
    super.key,
    required this.relatorioDespesas,
    required this.relatorioPlantoes,
    required this.saldo,
    required this.mes,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    );
    final nomeMes = DateFormat('MMMM', 'pt_BR').format(mes);
    final qtdPlantoes = relatorioPlantoes.quantidade;
    final qtdDespesas = relatorioDespesas.quantidade;

    return Column(
      children: [
        _buildSaldoCard(currencyFormat, saldo, nomeMes),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                'Previsto em $nomeMes',
                currencyFormat.format(relatorioPlantoes.total),
                '${qtdPlantoes == 1 ? '1 plantão' : '$qtdPlantoes plantões'}'
                    ' · ${currencyFormat.format(relatorioPlantoes.totalRecebido)} recebidos',
                Icons.work_outline,
                AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInfoCard(
                'Despesas em $nomeMes',
                currencyFormat.format(relatorioDespesas.total),
                qtdDespesas == 1 ? '1 despesa' : '$qtdDespesas despesas',
                Icons.receipt_long_outlined,
                AppColors.error,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSaldoCard(NumberFormat format, double saldo, String nomeMes) {
    final isPositive = saldo >= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPositive
              ? [AppColors.gradStart, AppColors.gradEnd]
              : [AppColors.error, AppColors.error.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo de $nomeMes',
            style: AppTypography.label.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            format.format(saldo),
            style: AppTypography.headline.copyWith(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    String title,
    String value,
    String subtitle,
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
