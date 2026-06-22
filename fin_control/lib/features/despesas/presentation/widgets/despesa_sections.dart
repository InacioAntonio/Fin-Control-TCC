import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class DespesaSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  const DespesaSearchBar({super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.search, color: AppColors.outline)),
        Expanded(child: TextField(controller: controller,
          decoration: InputDecoration(hintText: 'Buscar despesas...',
            hintStyle: AppTypography.body.copyWith(color: AppColors.outline),
            border: InputBorder.none, contentPadding: EdgeInsets.zero))),
      ]));
  }
}

class DespesaSmartHint extends StatelessWidget {
  const DespesaSmartHint({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.auto_awesome, color: AppColors.primary, size: 20), const SizedBox(width: 12),
        Expanded(child: RichText(
          text: TextSpan(style: AppTypography.body.copyWith(fontSize: 12, color: AppColors.onSurfaceVariant, height: 1.5),
            children: const [
              TextSpan(text: 'Categorização inteligente ativa. Despesas contendo '),
              TextSpan(text: 'UBER', style: TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(text: ', '),
              TextSpan(text: 'IFOOD', style: TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(text: ' ou '),
              TextSpan(text: 'FARMÁCIA', style: TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(text: ' são classificadas automaticamente.'),
            ]))),
      ]));
  }
}

class DespesaListSection extends StatelessWidget {
  final int itemCount;
  final Widget Function(int index) itemBuilder;
  const DespesaListSection({super.key, required this.itemCount, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Recentes', style: AppTypography.headlineSm.copyWith(fontWeight: FontWeight.bold, color: AppColors.onSurface)),
        TextButton(onPressed: () {},
          child: Text('VER TODAS', style: AppTypography.label.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600, letterSpacing: 1))),
      ]),
      const SizedBox(height: 16),
      ...List.generate(itemCount, itemBuilder),
    ]);
  }
}
