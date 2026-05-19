import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_helpers.dart';
import 'package:intl/intl.dart';

class DespesaExpenseCard extends StatelessWidget {
  final Despesa despesa;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const DespesaExpenseCard({
    super.key,
    required this.despesa,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final nome = despesa.categoria.nome;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _buildCategoriaIcon(nome),
              const SizedBox(width: 16),
              _buildInfo(nome),
              _buildActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriaIcon(String nome) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: DespesaHelpers.getColorForCategoria(nome),
        shape: BoxShape.circle,
      ),
      child: Icon(
        DespesaHelpers.getIconForCategoria(nome),
        color: DespesaHelpers.getIconColorForCategoria(nome),
        size: 24,
      ),
    );
  }

  Widget _buildInfo(String nome) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            despesa.descricao,
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                nome.toUpperCase(),
                style: AppTypography.label.copyWith(
                  fontSize: 10,
                  color: AppColors.onSurfaceVariant,
                  letterSpacing: 1,
                ),
              ),
              Container(
                width: 4,
                height: 4,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: const BoxDecoration(
                  color: AppColors.outlineVariant,
                  shape: BoxShape.circle,
                ),
              ),
              Text(
                DateFormat('dd MMM', 'pt_BR').format(despesa.data),
                style: AppTypography.body.copyWith(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'R\$ ${despesa.valor.toStringAsFixed(2)}',
          style: AppTypography.headlineSm.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.onSurface,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.edit, size: 20),
          color: AppColors.outline,
          onPressed: onEdit,
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          color: AppColors.error.withValues(alpha: 0.7),
          onPressed: onDelete,
        ),
      ],
    );
  }
}
