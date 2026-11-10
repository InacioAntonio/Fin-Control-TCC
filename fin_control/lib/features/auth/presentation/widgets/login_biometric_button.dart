import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class LoginBiometricButton extends StatelessWidget {
  const LoginBiometricButton({super.key});

  void _showError(BuildContext context) =>
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Autenticação Biométrica indisponível no momento.'),
        ),
      );

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: () => _showError(context),
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 14),
      side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      foregroundColor: AppColors.primary,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.fingerprint, size: 20),
        const SizedBox(width: 8),
        Text(
          'Entrar com Biometria',
          style: AppTypography.label.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
