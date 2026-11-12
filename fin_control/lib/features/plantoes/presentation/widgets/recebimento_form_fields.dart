import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:intl/intl.dart';

class CampoValorWidget extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const CampoValorWidget({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      style: AppTypography.title,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helperText,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        errorText: errorText,
        prefixText: 'R\$ ',
        prefixStyle: AppTypography.title.copyWith(
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class NfTextField extends StatelessWidget {
  final TextEditingController controller;
  const NfTextField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: AppTypography.title,
      decoration: const InputDecoration(
        labelText: 'Nº NF / RPA (opcional)',
        hintText: 'Ex: 12345',
        helperText: 'Número da Nota Fiscal ou RPA gerado para este plantão',
      ),
    );
  }
}

class ObsTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? errorText;
  const ObsTextField({
    super.key,
    required this.controller,
    this.label = 'Observações do Recebimento (opcional)',
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: 2,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        hintText:
            'Ex: Depósito parcial, retenção de ISS, acerto no próximo mês...',
        helperText: 'Justificativas de glosa ou anotações para conferência',
      ),
    );
  }
}

/// Data em que o dinheiro caiu (RF-06: começa em hoje, editável).
class DataPagamentoPicker extends StatelessWidget {
  final DateTime data;
  final ValueChanged<DateTime> onSelected;

  const DataPagamentoPicker({
    super.key,
    required this.data,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: data,
          firstDate: DateTime(2020),
          lastDate: DateTime.now().add(const Duration(days: 365)),
          locale: const Locale('pt', 'BR'),
          helpText: 'Data do pagamento',
        );
        if (picked != null) {
          onSelected(DateTime(picked.year, picked.month, picked.day));
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.event, color: AppColors.primary, size: 20),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Data do Pagamento',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
                Text(
                  DateFormat('dd/MM/yyyy').format(data),
                  style: AppTypography.title,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class MesCompetenciaPicker extends StatelessWidget {
  final DateTime? mesCompetencia;
  final ValueChanged<DateTime> onSelected;

  const MesCompetenciaPicker({
    super.key,
    required this.mesCompetencia,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final texto = mesCompetencia != null
        ? DateFormat('MM/yyyy').format(mesCompetencia!)
        : 'Selecionar';
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: mesCompetencia ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime.now().add(const Duration(days: 365)),
          locale: const Locale('pt', 'BR'),
          helpText: 'Mês de competência',
        );
        if (picked != null) onSelected(DateTime(picked.year, picked.month, 1));
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.date_range, color: AppColors.primary, size: 20),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mês de Competência',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
                Text(
                  texto,
                  style: AppTypography.title.copyWith(
                    color: mesCompetencia != null
                        ? AppColors.onSurface
                        : AppColors.outline,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BotaoConfirmarWidget extends StatelessWidget {
  final bool isSaving;
  final VoidCallback? onPressed;
  final String label;
  const BotaoConfirmarWidget({
    super.key,
    required this.isSaving,
    this.onPressed,
    this.label = 'Confirmar Recebimento',
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isSaving ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isSaving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: AppColors.onPrimary,
                  strokeWidth: 2,
                ),
              )
            : Text(
                label,
                style: AppTypography.title.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
