import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class StatusBadge extends StatelessWidget {
  final StatusServico status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color text;
    String label;

    switch (status) {
      case StatusServico.pago:
        bg = AppColors.pagoBg;
        text = AppColors.pagoText;
        label = 'Pago';
        break;
      case StatusServico.divergente:
        bg = AppColors.divergenteBg;
        text = AppColors.divergenteText;
        label = 'Divergente';
        break;
      case StatusServico.pendente:
      case StatusServico.cancelado:
        bg = AppColors.pendenteBg;
        text = AppColors.pendenteText;
        label = 'Pendente';
        break;
    }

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
