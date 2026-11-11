import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class SaldoMesSection extends StatelessWidget {
  /// Recebido no mês (valorRecebidoReal de PAGO/PARCIAL).
  final double totalReceitas;
  final double totalDespesas;

  /// Saldo já calculado no domínio (ADR-0005; docs/RULES.md R3).
  final double saldo;
  final int mes;
  final int ano;
  final VoidCallback onMesAnterior;
  final VoidCallback? onProximoMes;

  const SaldoMesSection({
    super.key,
    required this.totalReceitas,
    required this.totalDespesas,
    required this.saldo,
    required this.mes,
    required this.ano,
    required this.onMesAnterior,
    this.onProximoMes,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final isPositive = saldo >= 0;
    final nomeMes = DateFormat('MMMM yyyy', 'pt_BR').format(DateTime(ano, mes));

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
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildNavBar(nomeMes),
          const SizedBox(height: 16),
          Text(
            'Saldo',
            style: AppTypography.label.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            fmt.format(saldo),
            style: AppTypography.headline.copyWith(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 16),
          _buildRow(Icons.arrow_upward, 'Recebido', totalReceitas, fmt),
          const SizedBox(height: 8),
          _buildRow(Icons.arrow_downward, 'Despesas', totalDespesas, fmt),
        ],
      ),
    );
  }

  Widget _buildNavBar(String nomeMes) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, color: AppColors.onPrimary),
          onPressed: onMesAnterior,
          visualDensity: VisualDensity.compact,
        ),
        Text(
          nomeMes.toUpperCase(),
          style: AppTypography.label.copyWith(
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
          ),
        ),
        IconButton(
          icon: Icon(
            Icons.chevron_right,
            color: onProximoMes != null
                ? AppColors.onPrimary
                : AppColors.onPrimary.withValues(alpha: 0.3),
          ),
          onPressed: onProximoMes,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }

  Widget _buildRow(
    IconData icon,
    String label,
    double valor,
    NumberFormat fmt,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: AppColors.onPrimary.withValues(alpha: 0.85),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.label.copyWith(
            color: AppColors.onPrimary.withValues(alpha: 0.85),
          ),
        ),
        const Spacer(),
        Text(
          fmt.format(valor),
          style: AppTypography.label.copyWith(
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
