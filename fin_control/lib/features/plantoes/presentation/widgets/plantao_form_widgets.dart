import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:intl/intl.dart';

class PlantaoDataPicker extends StatelessWidget {
  final DateTime dataSelecionada;
  final VoidCallback onTap;

  const PlantaoDataPicker({
    super.key,
    required this.dataSelecionada,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dataFormatada = DateFormat('dd/MM/yyyy').format(dataSelecionada);
    return InkWell(
      onTap: onTap,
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
            const Icon(
              Icons.calendar_today,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Data do Plantão',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
                Text(dataFormatada, style: AppTypography.title),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PlantaoTipoDropdown extends StatelessWidget {
  final TipoPlantao? value;
  final ValueChanged<TipoPlantao?> onChanged;

  const PlantaoTipoDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<TipoPlantao>(
      initialValue: value,
      decoration: const InputDecoration(
        labelText: 'Tipo de Plantão',
        helperText: 'Turno ou regime de escala médica',
      ),
      hint: const Text('Selecione o turno'),
      items: TipoPlantao.values
          .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
          .toList(),
      onChanged: onChanged,
    );
  }
}

class PlantaoOrigemSelector extends StatelessWidget {
  final OrigemPlantao? value;
  final ValueChanged<OrigemPlantao> onChanged;

  const PlantaoOrigemSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Origem do Plantão',
          style: AppTypography.label.copyWith(
            color: AppColors.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildItem(
                origem: OrigemPlantao.fixo,
                label: 'Fixo',
                icon: Icons.push_pin_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildItem(
                origem: OrigemPlantao.extra,
                label: 'Extra / Coringa',
                icon: Icons.bolt_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildItem(
                origem: OrigemPlantao.troca,
                label: 'Cobertura / Troca',
                icon: Icons.swap_horiz_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildItem({
    required OrigemPlantao origem,
    required String label,
    required IconData icon,
  }) {
    final isSelected = value == origem;
    return InkWell(
      onTap: () => onChanged(origem),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainer.withValues(alpha: 0.6)
              : Colors.white,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? AppColors.primary
                  : AppColors.onSurfaceVariant,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? AppColors.primary
                    : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlantaoSalvarButton extends StatelessWidget {
  final bool isSaving;
  final VoidCallback? onPressed;
  const PlantaoSalvarButton({
    super.key,
    required this.isSaving,
    this.onPressed,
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
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: AppColors.onPrimary,
                  strokeWidth: 2,
                ),
              )
            : Text(
                'Salvar Plantão',
                style: AppTypography.title.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}

class PlantaoTipoServicoDropdown extends StatelessWidget {
  final TipoServico? value;
  final List<TipoServico> tiposDisponiveis;
  final ValueChanged<TipoServico?> onChanged;
  final bool isLoading;
  final String? errorMessage;
  final String? errorText;
  final VoidCallback? onRetry;
  final VoidCallback? onCadastrarNovo;

  const PlantaoTipoServicoDropdown({
    super.key,
    this.value,
    required this.tiposDisponiveis,
    required this.onChanged,
    this.isLoading = false,
    this.errorMessage,
    this.errorText,
    this.onRetry,
    this.onCadastrarNovo,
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
              'Carregando hospitais...',
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.05),
          border: Border.all(color: AppColors.error),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                errorMessage!,
                style: AppTypography.label.copyWith(color: AppColors.error),
              ),
            ),
            if (onRetry != null)
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Tentar novamente'),
              ),
          ],
        ),
      );
    }

    if (tiposDisponiveis.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline,
              color: AppColors.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Nenhum hospital/serviço cadastrado',
                style: AppTypography.label.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
            if (onCadastrarNovo != null)
              TextButton.icon(
                onPressed: onCadastrarNovo,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Cadastrar'),
              ),
          ],
        ),
      );
    }

    return DropdownButtonFormField<TipoServico>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: 'Hospital / Local de trabalho',
        helperText: 'Vínculo ou unidade de atendimento',
        errorText: errorText,
      ),
      hint: const Text('Selecione a unidade hospitalar'),
      items: tiposDisponiveis
          .map(
            (t) => DropdownMenuItem(
              value: t,
              child: Text('${t.nome}${t.local != null ? ' - ${t.local}' : ''}'),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}
