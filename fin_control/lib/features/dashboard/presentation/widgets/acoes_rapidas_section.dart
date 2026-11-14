import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/atoms/primary_gradient_button.dart';

/// Ações da Home: registrar plantão é a principal (a mais usada pelo
/// plantonista, único gradiente da tela); despesa e relatórios são ações
/// secundárias, em camada de tom.
class AcoesRapidasSection extends StatelessWidget {
  final VoidCallback onRegistrarPlantao;
  final VoidCallback onRegistrarDespesa;
  final VoidCallback onVerRelatorios;

  const AcoesRapidasSection({
    super.key,
    required this.onRegistrarPlantao,
    required this.onRegistrarDespesa,
    required this.onVerRelatorios,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryGradientButton(
          label: 'Registrar plantão',
          onPressed: onRegistrarPlantao,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _AcaoSecundaria(
                icone: Icons.receipt_long_outlined,
                rotulo: 'Nova despesa',
                onPressed: onRegistrarDespesa,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _AcaoSecundaria(
                icone: Icons.bar_chart_rounded,
                rotulo: 'Relatórios',
                onPressed: onVerRelatorios,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AcaoSecundaria extends StatelessWidget {
  final IconData icone;
  final String rotulo;
  final VoidCallback onPressed;

  const _AcaoSecundaria({
    required this.icone,
    required this.rotulo,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    icon: Icon(icone, size: 20),
    label: Text(rotulo, maxLines: 1, overflow: TextOverflow.ellipsis),
    style: TextButton.styleFrom(
      foregroundColor: AppColors.primary,
      backgroundColor: AppColors.surfaceContainerLowest,
      minimumSize: const Size.fromHeight(48),
      textStyle: AppTypography.titleSm,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
