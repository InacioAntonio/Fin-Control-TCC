import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_card.dart';
import 'package:fin_control/shared/widgets/atoms/status_badge.dart';

class ShiftListItem extends StatelessWidget {
  final Servico servico;

  const ShiftListItem({super.key, required this.servico});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClinicalCard(
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  servico.tipo.nome,
                  style: AppTypography.titleLg,
                ),
                const SizedBox(height: 4),
                Text(
                  '${servico.data.day}/${servico.data.month} • ${servico.quantidade.toInt()}h',
                  style: AppTypography.body.copyWith(
                    color: AppTypography.body.color?.withOpacity(0.7),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'R\$ ${servico.valorEsperado.toStringAsFixed(2)}',
                  style: AppTypography.headlineSm,
                ),
                const SizedBox(height: 8),
                StatusBadge(status: servico.status),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
