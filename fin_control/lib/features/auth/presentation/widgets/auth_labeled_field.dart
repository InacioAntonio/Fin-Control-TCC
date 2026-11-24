import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';

class AuthLabeledField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool obscureText;
  final VoidCallback? onToggle;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const AuthLabeledField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.obscureText = false,
    this.onToggle,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(
            color: AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        ClinicalTextField(
          controller: controller,
          hintText: hint,
          icon: icon,
          isPassword: onToggle != null,
          obscureText: obscureText,
          onTogglePassword: onToggle,
          errorText: errorText,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
