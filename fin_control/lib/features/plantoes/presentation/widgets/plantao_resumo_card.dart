import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class PlantaoResumoCard extends StatelessWidget {
  final Servico servico;

  const PlantaoResumoCard({super.key, required this.servico});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final statusColor = _getStatusColor(servico.status);
    final statusLabel = _getStatusLabel(servico.status);
    final hospital = servico.tipo.local?.trim();
    final temHospital = hospital != null && hospital.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.local_hospital_outlined,
              color: statusColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  servico.tipo.nome,
                  style: AppTypography.label.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${temHospital ? '$hospital • ' : ''}${_formatDate(servico.data)} • ${_getTurnoLabel()}${servico.origemPlantao != null ? ' • ${servico.origemPlantao!.label}' : ''}',
                  style: AppTypography.body.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmt.format(servico.valorBrutoPrevisto),
                style: AppTypography.label.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  statusLabel,
                  style: AppTypography.label.copyWith(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM', 'pt_BR').format(date);
  }

  String _getTurnoLabel() {
    return servico.tipoPlantao?.label ?? 'Diurno';
  }

  Color _getStatusColor(StatusServico status) {
    return switch (status) {
      StatusServico.pago => AppColors.secondary,
      StatusServico.pendente => Colors.orange,
      StatusServico.pagoParcial => AppColors.error,
      StatusServico.atrasado => AppColors.error.withValues(alpha: 0.8),
      StatusServico.cancelado => AppColors.onSurfaceVariant,
      StatusServico.divergente => AppColors.error,
    };
  }

  String _getStatusLabel(StatusServico status) {
    return switch (status) {
      StatusServico.pago => 'Pago',
      StatusServico.pendente => 'Pendente',
      StatusServico.pagoParcial => 'Parcial',
      StatusServico.atrasado => 'Atrasado',
      StatusServico.cancelado => 'Cancelado',
      StatusServico.divergente => 'Divergente',
    };
  }
}
