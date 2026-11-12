import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/resumo_recebimentos.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/extensions/status_servico_extension.dart';

/// Resumo do plantão: esperado, recebido, glosas e quanto falta (RN-03/RN-04).
/// Widget puro: os números vêm de [ResumoRecebimentos], calculado no domínio.
class ResumoRecebimentosCard extends StatelessWidget {
  final double esperado;
  final ResumoRecebimentos resumo;
  final StatusServico status;

  const ResumoRecebimentosCard({
    super.key,
    required this.esperado,
    required this.resumo,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _linha('Esperado', fmt.format(esperado)),
          const SizedBox(height: 8),
          _linha('Recebido', fmt.format(resumo.recebido)),
          if (resumo.glosaReconhecida > 0) ...[
            const SizedBox(height: 8),
            _linha(
              'Glosa reconhecida',
              fmt.format(resumo.glosaReconhecida),
              cor: AppColors.onSurfaceVariant,
            ),
          ],
          if (resumo.glosaContestada > 0) ...[
            const SizedBox(height: 8),
            _linha(
              'Glosa contestada',
              fmt.format(resumo.glosaContestada),
              cor: AppColors.tertiary,
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              Expanded(
                child: _linha(
                  'Em aberto',
                  fmt.format(resumo.saldoAberto),
                  destaque: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: status.bgColor.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status.label,
              style: AppTypography.label.copyWith(
                color: status.textColor,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _linha(
    String rotulo,
    String valor, {
    bool destaque = false,
    Color? cor,
  }) {
    final estilo = destaque ? AppTypography.title : AppTypography.body;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          rotulo,
          style: estilo.copyWith(color: cor ?? AppColors.onSurfaceVariant),
        ),
        Text(
          valor,
          style: estilo.copyWith(
            color: cor ?? AppColors.onSurface,
            fontWeight: destaque ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
