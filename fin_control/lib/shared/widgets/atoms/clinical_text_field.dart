import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class ClinicalTextField extends StatelessWidget {
  final String hintText;
  final IconData icon;
  final bool isPassword;
  final bool obscureText;
  final VoidCallback? onTogglePassword;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final int? maxLength;

  const ClinicalTextField({
    super.key,
    required this.hintText,
    required this.icon,
    this.isPassword = false,
    this.obscureText = false,
    this.onTogglePassword,
    this.controller,
    this.keyboardType,
    this.inputFormatters,
    this.enabled = true,
    this.maxLength,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _buildContainerDecoration(),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        enabled: enabled,
        maxLength: maxLength,
        textAlign: TextAlign.start,
        style: _buildTextStyle(),
        decoration: _buildInputDecoration(),
      ),
    );
  }

  BoxDecoration _buildContainerDecoration() {
    return BoxDecoration(
      color: AppColors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(4),
    );
  }

  TextStyle _buildTextStyle() {
    return AppTypography.body.copyWith(
      color: AppColors.onSurface,
      fontSize: 14,
    );
  }

  InputDecoration _buildInputDecoration() {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTypography.body.copyWith(color: AppColors.outlineVariant),
      prefixIcon: Icon(icon, color: AppColors.outline, size: 20),
      suffixIcon: _buildSuffixIcon(),
      border: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      focusedBorder: _buildFocusedBorder(),
    );
  }

  Widget? _buildSuffixIcon() {
    if (!isPassword) return null;
    return IconButton(
      icon: Icon(
        obscureText ? Icons.visibility_off : Icons.visibility,
        color: AppColors.outline,
        size: 20,
      ),
      onPressed: onTogglePassword,
    );
  }

  InputBorder _buildFocusedBorder() {
    return const UnderlineInputBorder(
      borderSide: BorderSide(color: AppColors.primary, width: 2),
    );
  }
}
