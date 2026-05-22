import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:intl/intl.dart';

class PlantaoPendenteCard extends StatelessWidget {
  final Servico servico;
  final VoidCallback onTap;

  const PlantaoPendenteCard({
    super.key,
    required this.servico,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                _buildLeadingIcon(),
                const SizedBox(width: 16),
                _buildInfo(),
                _buildValor(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeadingIcon() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.pendenteBg.withValues(alpha: 0.3),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.schedule,
        color: AppColors.pendenteText,
        size: 24,
      ),
    );
  }

  Widget _buildInfo() {
    final dataFormatada = DateFormat('dd/MM/yyyy').format(servico.data);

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
          const SizedBox(height: 4),
          Text(
            '$dataFormatada • ${servico.quantidade.toStringAsFixed(0)}h',
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          if (servico.tipo.local != null) ...[
            const SizedBox(height: 2),
            Text(
              servico.tipo.local!,
              style: AppTypography.label.copyWith(
                color: AppColors.outline,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildValor() {
    final valorFormatado = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    ).format(servico.valorEsperado);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(valorFormatado, style: AppTypography.title),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.pendenteBg.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'PENDENTE',
            style: AppTypography.label.copyWith(
              color: AppColors.pendenteText,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }
}
