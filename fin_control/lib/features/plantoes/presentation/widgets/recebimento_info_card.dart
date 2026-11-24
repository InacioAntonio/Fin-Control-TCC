import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:intl/intl.dart';

class RecebimentoInfoCard extends StatelessWidget {
  final Servico servico;

  const RecebimentoInfoCard({super.key, required this.servico});

  @override
  Widget build(BuildContext context) {
    final s = servico;
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dateFmt = DateFormat('dd/MM/yyyy');
    final desconto = s.percentualDesconto > 0
        ? fmt.format(s.valorBrutoPrevisto - s.valorLiquidoPrevisto)
        : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_hospital_outlined,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.tipo.nome,
                  style: AppTypography.title,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (s.tipo.local != null) ...[
            const SizedBox(height: 4),
            Text(
              s.tipo.local!,
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
          if (s.tipoPlantao != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                s.tipoPlantao!.label,
                style: AppTypography.label.copyWith(
                  color: AppColors.primary,
                  fontSize: 11,
                ),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          _linha('Data', dateFmt.format(s.data)),
          const SizedBox(height: 8),
          _linha(
            'Horas',
            '${s.quantidade.toStringAsFixed(0)}h × ${fmt.format(s.valorHora)}/h',
          ),
          const SizedBox(height: 8),
          _linha('Valor Bruto', fmt.format(s.valorBrutoPrevisto)),
          if (desconto != null) ...[
            const SizedBox(height: 8),
            _linha(
              'Desconto (${s.percentualDesconto}%)',
              '− $desconto',
              cor: AppColors.error,
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          _linha(
            'Valor Líquido Esperado',
            fmt.format(s.valorLiquidoPrevisto),
            destaque: true,
          ),
        ],
      ),
    );
  }

  Widget _linha(
    String label,
    String valor, {
    bool destaque = false,
    Color? cor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        Text(
          valor,
          style: destaque
              ? AppTypography.title.copyWith(
                  color: AppColors.primary,
                  fontSize: 16,
                )
              : AppTypography.title.copyWith(color: cor ?? AppColors.onSurface),
        ),
      ],
    );
  }
}

class RecebimentoDetalheRow extends StatelessWidget {
  final String label, valor;
  final bool destaque;
  const RecebimentoDetalheRow(
    this.label,
    this.valor, {
    super.key,
    this.destaque = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        Text(
          valor,
          style: destaque
              ? AppTypography.title.copyWith(color: AppColors.primary)
              : AppTypography.title,
        ),
      ],
    );
  }
}
