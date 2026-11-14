import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class AcoesRapidasSection extends StatelessWidget {
  final VoidCallback onRegistrarPlantao;
  final VoidCallback onRegistrarDespesa;
  final VoidCallback onVerRelatorios;

  const AcoesRapidasSection({
    super.key,
    required this.onRegistrarPlantao,
    required this.onRegistrarDespesa,
    required this.onVerRelatorios,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'AÇÕES RÁPIDAS',
          style: AppTypography.label.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildAcaoButton(
                icon: Icons.add_circle_outline,
                label: 'Registrar\nNovo Plantão',
                onPressed: onRegistrarPlantao,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildAcaoButton(
                icon: Icons.receipt_long_outlined,
                label: 'Registrar\nDespesa',
                onPressed: onRegistrarDespesa,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildAcaoButton(
                icon: Icons.bar_chart_outlined,
                label: 'Ver\nRelatórios',
                onPressed: onVerRelatorios,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAcaoButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.label.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
