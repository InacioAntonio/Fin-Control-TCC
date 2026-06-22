import 'package:flutter/material.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';

class CategoriaDropdown extends StatelessWidget {
  final List<CategoriaDespesa> categorias;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final bool isLoading;

  const CategoriaDropdown({super.key, required this.categorias, this.selectedId, required this.onChanged, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    return DropdownButtonFormField<String>(key: ValueKey('cat_$selectedId'), initialValue: selectedId,
      decoration: InputDecoration(labelText: 'Categoria', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
      items: categorias.map((c) => DropdownMenuItem<String>(value: c.id, child: Text(c.nome))).toList(),
      onChanged: onChanged);
  }
}
