import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';

class LoginLabel extends StatelessWidget {
  final TextEditingController controller;
  final String label, hint;
  final IconData icon;
  final bool isPassword, obscureText;
  final VoidCallback? onTogglePassword;
  final Widget? trailing;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const LoginLabel({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.isPassword = false,
    this.obscureText = false,
    this.onTogglePassword,
    this.trailing,
    this.errorText,
    this.onChanged,
  });

  TextStyle get _style => AppTypography.label.copyWith(
    color: AppColors.onSurfaceVariant,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      trailing != null
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: _style),
                trailing!,
              ],
            )
          : Text(label, style: _style),
      const SizedBox(height: 6),
      ClinicalTextField(
        controller: controller,
        hintText: hint,
        icon: icon,
        isPassword: isPassword,
        obscureText: obscureText,
        onTogglePassword: onTogglePassword,
        errorText: errorText,
        onChanged: onChanged,
      ),
    ],
  );
}
