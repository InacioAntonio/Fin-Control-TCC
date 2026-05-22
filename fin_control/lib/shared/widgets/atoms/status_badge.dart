import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/extensions/status_servico_extension.dart';

class StatusBadge extends StatelessWidget {
  final StatusServico status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final bg = status.bgColor;
    final text = status.textColor;
    final label = status.label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.label.copyWith(
          color: text,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
