import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class ShiftListOrganism extends StatelessWidget {
  const ShiftListOrganism({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              'ÚLTIMOS PLANTÕES',
              style: AppTypography.headlineSm.copyWith(
                fontSize: 20,
                color: AppColors.onSurface,
                letterSpacing: 1.0, // 0.05em
              ),
            ),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Ver todos',
                style: AppTypography.body.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildItem(
          hospital: 'Hospital Sírio-Libanês',
          data: '12 Out • 12h Diurno',
          valor: 'R\$ 1.800',
          status: StatusServico.pendente,
          icon: Icons.local_hospital,
        ),
        const SizedBox(height: 12),
        _buildItem(
          hospital: 'Hospital Albert Einstein',
          data: '10 Out • 12h Noturno',
          valor: 'R\$ 2.200',
          status: StatusServico.pago,
          icon: Icons.emergency,
        ),
        const SizedBox(height: 12),
        _buildItem(
          hospital: 'Santa Casa',
          data: '08 Out • 6h Diurno',
          valor: 'R\$ 900',
          status: StatusServico.divergente,
          icon: Icons.warning,
        ),
      ],
    );
  }

  Widget _buildItem({
    required String hospital,
    required String data,
    required String valor,
    required StatusServico status,
    required IconData icon,
  }) {
    Color iconColor;
    Color iconBgColor;
    Color statusBgColor;
    Color statusTextColor;
    String statusText;

    switch (status) {
      case StatusServico.pendente:
        iconColor = AppColors.tertiaryContainer;
        iconBgColor = AppColors.tertiaryContainer.withValues(alpha: 0.2);
        statusBgColor = AppColors.tertiaryContainer;
        statusTextColor = AppColors.onTertiaryContainer;
        statusText = 'Pendente';
        break;
      case StatusServico.pago:
        iconColor = AppColors.secondary;
        iconBgColor = AppColors.secondaryContainer.withValues(alpha: 0.2);
        statusBgColor = AppColors.secondaryContainer;
        statusTextColor = AppColors.onSecondaryContainer;
        statusText = 'Pago';
        break;
      case StatusServico.divergente:
        iconColor = AppColors.error;
        iconBgColor = AppColors.errorContainer.withValues(alpha: 0.2);
        statusBgColor = AppColors.errorContainer;
        statusTextColor = AppColors.onErrorContainer;
        statusText = 'Divergente';
        break;
      default:
        iconColor = AppColors.outline;
        iconBgColor = AppColors.surfaceContainerHigh;
        statusBgColor = AppColors.surfaceContainerHigh;
        statusTextColor = AppColors.onSurfaceVariant;
        statusText = 'Cancelado';
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.15)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {},
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: iconBgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: iconColor),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hospital,
                              style: AppTypography.headlineSm.copyWith(
                                fontSize: 18,
                                color: AppColors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              data,
                              style: AppTypography.body.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      valor,
                      style: AppTypography.headlineSm.copyWith(
                        fontSize: 18,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusText,
                        style: AppTypography.label.copyWith(
                          color: statusTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
