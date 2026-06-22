import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

enum DivergenciaSegmento { pendentes, resolvidos }

class DivergenciaSegmentControl extends StatelessWidget {
  final DivergenciaSegmento selected;
  final ValueChanged<DivergenciaSegmento> onChanged;

  const DivergenciaSegmentControl({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _button(DivergenciaSegmento.pendentes, 'Pendentes'),
          _button(DivergenciaSegmento.resolvidos, 'Resolvidos'),
        ],
      ),
    );
  }

  Widget _button(DivergenciaSegmento segmento, String label) {
    final isSelected = selected == segmento;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(segmento),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.surfaceContainerLowest
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.onSurface.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.label.copyWith(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? AppColors.primary
                  : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
