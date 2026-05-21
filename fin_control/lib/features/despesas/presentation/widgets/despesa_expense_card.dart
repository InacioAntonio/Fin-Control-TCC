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

  String _formatarData(DateTime data) {
    final agora = DateTime.now();
    final diferenca = agora.difference(data).inDays;

    if (diferenca == 0) {
      return 'Hoje, ${DateFormat('HH:mm').format(data)}';
    } else if (diferenca == 1) {
      return 'Ontem';
    } else {
      return DateFormat('dd MMM', 'pt_BR').format(data);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nome = despesa.categoria.nome;

    return Dismissible(
      key: Key(despesa.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(
          Icons.delete_outline,
          color: AppColors.onPrimary,
          size: 24,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.outlineVariant.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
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
                _buildValor(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriaIcon(String nome) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: DespesaHelpers.getColorForCategoria(nome),
        shape: BoxShape.circle,
      ),
      child: Icon(
        DespesaHelpers.getIconForCategoria(nome),
        color: DespesaHelpers.getIconColorForCategoria(nome),
        size: 26,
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
              fontSize: 16,
              color: AppColors.onSurface,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Flexible(
                child: Text(
                  nome.toUpperCase(),
                  style: AppTypography.label.copyWith(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '•',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.outlineVariant,
                  ),
                ),
              ),
              Text(
                _formatarData(despesa.data),
                style: AppTypography.body.copyWith(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildValor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'R\$',
          style: AppTypography.label.copyWith(
            fontSize: 10,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        Text(
          despesa.valor.toStringAsFixed(2).replaceAll('.', ','),
          style: AppTypography.headlineSm.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}
