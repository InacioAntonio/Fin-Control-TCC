import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_helpers.dart';

class DespesaSummaryCard extends StatelessWidget {
  final double totalMes;
  final String? categoriaMaiorGasto;
  final double? valorMaiorGasto;

  const DespesaSummaryCard({
    super.key,
    required this.totalMes,
    this.categoriaMaiorGasto,
    this.valorMaiorGasto,
  });

  @override
  Widget build(BuildContext context) {
    final percentual = totalMes > 0 && valorMaiorGasto != null
        ? (valorMaiorGasto! / totalMes * 100).toInt()
        : 0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            _buildDecorativeBlur(),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTotalLabel(),
                  const SizedBox(height: 8),
                  _buildTotalValue(),
                  const SizedBox(height: 16),
                  Divider(
                    color: AppColors.outlineVariant.withValues(alpha: 0.2),
                    height: 1,
                  ),
                  const SizedBox(height: 16),
                  _buildMaiorGastoRow(percentual),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDecorativeBlur() {
    return Positioned(
      top: -50,
      right: -50,
      child: Container(
        width: 150,
        height: 150,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primaryContainer.withValues(alpha: 0.3),
              AppColors.secondaryContainer.withValues(alpha: 0.3),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildTotalLabel() {
    return Text(
      'Total do Mês',
      style: AppTypography.label.copyWith(
        color: AppColors.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildTotalValue() {
    final valorFormatado = totalMes.toStringAsFixed(2).replaceAll('.', ',');
    return Text(
      'R\$ $valorFormatado',
      style: AppTypography.display.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        color: AppColors.onSurface,
      ),
    );
  }

  Widget _buildMaiorGastoRow(int percentual) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: categoriaMaiorGasto != null
                ? DespesaHelpers.getColorForCategoria(categoriaMaiorGasto!)
                : AppColors.surfaceContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            categoriaMaiorGasto != null
                ? DespesaHelpers.getIconForCategoria(categoriaMaiorGasto!)
                : Icons.receipt_long,
            color: AppColors.onSurfaceVariant,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MAIOR GASTO',
                style: AppTypography.label.copyWith(
                  fontSize: 10,
                  color: AppColors.onSurfaceVariant,
                  letterSpacing: 1,
                ),
              ),
              Text(
                categoriaMaiorGasto ?? '-',
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              valorMaiorGasto != null
                  ? 'R\$ ${valorMaiorGasto!.toStringAsFixed(2).replaceAll('.', ',')}'
                  : 'R\$ 0,00',
              style: AppTypography.headlineSm.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
            Text(
              '$percentual% do total',
              style: AppTypography.body.copyWith(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
