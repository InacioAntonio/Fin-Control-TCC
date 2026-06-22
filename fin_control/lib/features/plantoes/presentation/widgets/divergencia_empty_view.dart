import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_segment_control.dart';

class DivergenciaEmptyView extends StatelessWidget {
  final String query;
  final DivergenciaSegmento segmento;

  const DivergenciaEmptyView({
    super.key,
    required this.query,
    required this.segmento,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Center(
        child: Text(
          query.isNotEmpty
              ? 'Nenhum resultado para "$query"'
              : segmento == DivergenciaSegmento.pendentes
                  ? 'Nenhuma divergência pendente'
                  : 'Nenhuma divergência resolvida',
          textAlign: TextAlign.center,
          style: AppTypography.body.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
