import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class PendentesMesHeader extends StatelessWidget {
  final String mes;
  const PendentesMesHeader({super.key, required this.mes});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Text(
        mes.toUpperCase(),
        style: AppTypography.label.copyWith(
          color: AppColors.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          fontSize: 12,
        ),
      ),
    );
  }
}
