import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/extensions/status_servico_extension.dart';
import 'package:intl/intl.dart';

class RecebimentoFeedbackCard extends StatelessWidget {
  final ResultadoCalculoStatus status;

  const RecebimentoFeedbackCard({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    if (status.status == StatusServico.pago && status.diferenca == 0) {
      return const FeedbackCorretoWidget();
    }
    if (status.diferenca.abs() > 0.01) {
      return FeedbackDivergenteWidget(diferenca: status.diferenca);
    }
    return FeedbackPreviewStatusWidget(
      mensagem: status.status.label,
      bg: status.status.bgColor,
      textColor: status.status.textColor,
      icon: Icons.info_outline,
    );
  }
}

class FeedbackCorretoWidget extends StatelessWidget {
  const FeedbackCorretoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pagoBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.pagoText, size: 20),
          const SizedBox(width: 12),
          Text(
            'Valor correto — sem divergências',
            style: AppTypography.title.copyWith(color: AppColors.pagoText),
          ),
        ],
      ),
    );
  }
}

class FeedbackDivergenteWidget extends StatelessWidget {
  final double diferenca;
  const FeedbackDivergenteWidget({super.key, required this.diferenca});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final sinal = diferenca > 0 ? '+' : '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.divergenteBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.divergenteText,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Divergência detectada',
                  style: AppTypography.title.copyWith(
                    color: AppColors.divergenteText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Diferença: $sinal${fmt.format(diferenca)}',
                  style: AppTypography.body.copyWith(
                    color: AppColors.divergenteText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FeedbackPreviewStatusWidget extends StatelessWidget {
  final String mensagem;
  final Color bg;
  final Color textColor;
  final IconData icon;
  const FeedbackPreviewStatusWidget({
    super.key,
    required this.mensagem,
    required this.bg,
    required this.textColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mensagem,
              style: AppTypography.title.copyWith(color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}
