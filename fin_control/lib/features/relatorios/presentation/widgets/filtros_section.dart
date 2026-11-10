import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class FiltrosSection extends StatelessWidget {
  final DateTime mesSelecionado;
  final ValueChanged<DateTime> onMesChanged;

  const FiltrosSection({
    super.key,
    required this.mesSelecionado,
    required this.onMesChanged,
  });

  @override
  Widget build(BuildContext context) {
    final mesFormatado = DateFormat(
      'MMMM yyyy',
      'pt_BR',
    ).format(mesSelecionado);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Período',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  mesFormatado.toUpperCase(),
                  style: AppTypography.title.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          _buildNavButton(
            icon: Icons.chevron_left,
            onPressed: () => _mudarMes(-1),
          ),
          const SizedBox(width: 8),
          _buildNavButton(
            icon: Icons.chevron_right,
            onPressed: () => _mudarMes(1),
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, color: AppColors.primary),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _mudarMes(int delta) {
    final novoMes = DateTime(
      mesSelecionado.year,
      mesSelecionado.month + delta,
      1,
    );
    onMesChanged(novoMes);
  }
}
