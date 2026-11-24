import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/extensions/status_servico_extension.dart';
import 'package:intl/intl.dart';

class PlantaoListItem extends StatelessWidget {
  static final _dateFmt = DateFormat('dd/MM/yyyy');
  static final _mesFmt = DateFormat('MMM/yyyy', 'pt_BR');

  final Servico servico;
  final NumberFormat currencyFmt;
  final VoidCallback onTap;

  const PlantaoListItem({
    super.key,
    required this.servico,
    required this.currencyFmt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dataFmt = _dateFmt.format(servico.data);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _buildLeading(),
                const SizedBox(width: 14),
                _buildInfo(dataFmt),
                _buildTrailing(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeading() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: servico.status.bgColor.withValues(alpha: 0.4),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.medical_services_outlined,
        size: 22,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildInfo(String dataFmt) {
    final hospital = servico.tipo.local?.trim();
    final temHospital = hospital != null && hospital.isNotEmpty;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            servico.tipo.nome,
            style: AppTypography.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            '${temHospital ? '$hospital • ' : ''}$dataFmt • ${servico.quantidade.toStringAsFixed(0)}h'
            '${servico.tipoPlantao != null ? ' • ${servico.tipoPlantao!.label}' : ''}'
            '${servico.origemPlantao != null ? ' • ${servico.origemPlantao!.label}' : ''}',
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (_competenciaDiferenteDaData) ...[
            const SizedBox(height: 3),
            Text(
              'competência ${_mesFmt.format(servico.mesReferencia).replaceAll('.', '')}',
              style: AppTypography.label.copyWith(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// O plantão conta num mês diferente do da data (docs/RULES.md, R5).
  bool get _competenciaDiferenteDaData {
    final ref = servico.mesReferencia;
    final data = servico.data.isUtc ? servico.data.toLocal() : servico.data;
    return ref.year != data.year || ref.month != data.month;
  }

  Widget _buildTrailing() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          currencyFmt.format(servico.valorLiquidoPrevisto),
          style: AppTypography.title,
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: servico.status.bgColor.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            servico.status.label,
            style: AppTypography.label.copyWith(
              color: servico.status.textColor,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
