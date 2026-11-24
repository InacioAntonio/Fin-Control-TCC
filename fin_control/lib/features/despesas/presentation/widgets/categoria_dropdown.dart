import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';

class CategoriaDropdown extends StatelessWidget {
  final List<CategoriaDespesa> categorias;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final bool isLoading;
  final String? errorText;

  const CategoriaDropdown({
    super.key,
    required this.categorias,
    this.selectedId,
    required this.onChanged,
    this.isLoading = false,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Carregando categorias...',
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    return DropdownButtonFormField<String>(
      key: ValueKey('cat_$selectedId'),
      initialValue: selectedId,
      decoration: InputDecoration(
        labelText: 'Categoria da Despesa',
        hintText: 'Selecione a categoria',
        helperText: 'Classifique o gasto operacional, médico ou pessoal',
        errorText: errorText,
      ),
      items: categorias
          .map(
            (c) => DropdownMenuItem<String>(
              value: c.id,
              child: Text(c.nome, style: AppTypography.body),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}
