import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/router/app_router.dart';

class SupportTablesSection extends StatelessWidget {
  const SupportTablesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildOutlinedButton(
                icon: Icons.work_outline,
                label: 'Serviços',
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.plantoes),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildOutlinedButton(
                icon: Icons.label_outline,
                label: 'Categorias',
                onPressed: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.despesasCategorias),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildOutlinedButton(
                icon: Icons.receipt_long_outlined,
                label: 'Despesas',
                foregroundColor: AppColors.error,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.despesas),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildOutlinedButton(
                icon: Icons.schedule,
                label: 'Pendentes',
                foregroundColor: AppColors.tertiary,
                onPressed: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.plantoesPendentes),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildOutlinedButton(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Financeiro',
          onPressed: () =>
              Navigator.of(context).pushNamed(AppRoutes.financeiroDashboard),
        ),
      ],
    );
  }

  Widget _buildOutlinedButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? foregroundColor,
  }) {
    final color = foregroundColor ?? AppColors.primary;

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, style: AppTypography.label),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
