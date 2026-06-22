import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:intl/intl.dart';

class PlantaoDataPicker extends StatelessWidget {
  final DateTime dataSelecionada;
  final VoidCallback onTap;

  const PlantaoDataPicker({super.key, required this.dataSelecionada, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dataFormatada = DateFormat('dd/MM/yyyy').format(dataSelecionada);
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12),
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(border: Border.all(color: AppColors.outlineVariant), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          const Icon(Icons.calendar_today, color: AppColors.primary, size: 20), const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Data do Plantão', style: AppTypography.label.copyWith(color: AppColors.onSurfaceVariant, fontSize: 11)),
            Text(dataFormatada, style: AppTypography.title),
          ]),
        ])));
  }
}

class PlantaoTipoDropdown extends StatelessWidget {
  final TipoPlantao? value;
  final ValueChanged<TipoPlantao?> onChanged;

  const PlantaoTipoDropdown({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<TipoPlantao>(initialValue: value,
      decoration: InputDecoration(labelText: 'Tipo de Plantão',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2))),
      hint: const Text('Selecione'),
      items: TipoPlantao.values.map((t) => DropdownMenuItem(value: t, child: Text(t.label))).toList(),
      onChanged: onChanged);
  }
}

class PlantaoSalvarButton extends StatelessWidget {
  final bool isSaving;
  final VoidCallback? onPressed;
  const PlantaoSalvarButton({super.key, required this.isSaving, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: double.infinity, child: ElevatedButton(
      onPressed: isSaving ? null : onPressed,
      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      child: isSaving
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppColors.onPrimary, strokeWidth: 2))
          : Text('Salvar Plantão', style: AppTypography.title.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.bold))));
  }
}

class PlantaoTipoServicoDropdown extends StatelessWidget {
  final TipoServico? value;
  final List<TipoServico> tiposDisponiveis;
  final ValueChanged<TipoServico?> onChanged;
  final bool isLoading;

  const PlantaoTipoServicoDropdown({super.key, this.value, required this.tiposDisponiveis, required this.onChanged, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(border: Border.all(color: AppColors.outlineVariant), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
          const SizedBox(width: 12),
          Text('Carregando hospitais...', style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)),
        ]));
    }
    return DropdownButtonFormField<TipoServico>(initialValue: value,
      decoration: InputDecoration(labelText: 'Hospital / Local de trabalho',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2))),
      hint: const Text('Selecione'),
      items: tiposDisponiveis.map((t) => DropdownMenuItem(value: t,
          child: Text('${t.nome}${t.local != null ? ' - ${t.local}' : ''}'))).toList(),
      onChanged: onChanged);
  }
}
