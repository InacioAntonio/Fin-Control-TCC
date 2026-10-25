import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';

class DespesaPeriodoSelector extends StatelessWidget {
  final DateTime mesSelecionado;
  final ValueChanged<DateTime> onMesChanged;

  const DespesaPeriodoSelector({
    super.key,
    required this.mesSelecionado,
    required this.onMesChanged,
  });

  @override
  Widget build(BuildContext context) {
    final mesFormatado =
        DateFormat('MMMM yyyy', 'pt_BR').format(mesSelecionado);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: AppColors.primary),
            onPressed: () {
              final novoMes = DateTime(
                mesSelecionado.year,
                mesSelecionado.month - 1,
                1,
              );
              onMesChanged(novoMes);
            },
          ),
          Text(
            mesFormatado.toUpperCase(),
            style: AppTypography.title.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, color: AppColors.primary),
            onPressed: () {
              final novoMes = DateTime(
                mesSelecionado.year,
                mesSelecionado.month + 1,
                1,
              );
              onMesChanged(novoMes);
            },
          ),
        ],
      ),
    );
  }
}

class DespesaCategoriaChips extends StatelessWidget {
  final List<CategoriaDespesa> categorias;
  final String? categoriaSelecionadaId;
  final ValueChanged<String?> onCategoriaSelected;

  const DespesaCategoriaChips({
    super.key,
    required this.categorias,
    required this.categoriaSelecionadaId,
    required this.onCategoriaSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (categorias.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Todas'),
              selected: categoriaSelecionadaId == null,
              onSelected: (_) => onCategoriaSelected(null),
              selectedColor: AppColors.primary.withValues(alpha: 0.15),
              labelStyle: TextStyle(
                color: categoriaSelecionadaId == null
                    ? AppColors.primary
                    : AppColors.onSurfaceVariant,
                fontWeight: categoriaSelecionadaId == null
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
          ...categorias.map((c) {
            final isSelected = categoriaSelecionadaId == c.id;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c.nome),
                selected: isSelected,
                onSelected: (_) =>
                    onCategoriaSelected(isSelected ? null : c.id),
                selectedColor: AppColors.primary.withValues(alpha: 0.15),
                labelStyle: TextStyle(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class DespesaSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  const DespesaSearchBar({
    super.key,
    this.controller,
    this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Icon(Icons.search, color: AppColors.outline),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: 'Buscar despesas por descrição...',
                hintStyle: AppTypography.body.copyWith(
                  color: AppColors.placeholder,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (controller != null && controller!.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close, size: 18, color: AppColors.outline),
              onPressed: () {
                controller!.clear();
                onChanged?.call('');
                onClear?.call();
              },
            ),
        ],
      ),
    );
  }
}

class DespesaSmartHint extends StatelessWidget {
  const DespesaSmartHint({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: AppTypography.body.copyWith(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                  height: 1.5,
                ),
                children: const [
                  TextSpan(
                    text:
                        'Categorização inteligente ativa. Despesas contendo ',
                  ),
                  TextSpan(
                    text: 'UBER',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ', '),
                  TextSpan(
                    text: 'IFOOD',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ' ou '),
                  TextSpan(
                    text: 'FARMÁCIA',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ' são classificadas automaticamente.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DespesaListSection extends StatelessWidget {
  final int itemCount;
  final Widget Function(int index) itemBuilder;
  final VoidCallback? onVerTodas;
  final bool isShowingAll;
  final bool showToggleButton;

  const DespesaListSection({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.onVerTodas,
    this.isShowingAll = false,
    this.showToggleButton = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isShowingAll ? 'Todas as Despesas' : 'Recentes',
              style: AppTypography.headlineSm.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
            if (showToggleButton && onVerTodas != null)
              TextButton(
                onPressed: onVerTodas,
                child: Text(
                  isShowingAll ? 'VER MENOS' : 'VER TODAS',
                  style: AppTypography.label.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (itemCount == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'Nenhuma despesa para exibir.',
                style: AppTypography.body.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          ...List.generate(itemCount, itemBuilder),
      ],
    );
  }
}
