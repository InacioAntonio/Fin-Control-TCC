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
  final String? helperText;
  final String? labelText;
  final String? suffixText;
  final String? errorText;
  final int? errorMaxLines;
  final ValueChanged<String>? onChanged;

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
    this.helperText,
    this.labelText,
    this.suffixText,
    this.errorText,
    this.errorMaxLines,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      enabled: enabled,
      maxLength: maxLength,
      onChanged: onChanged,
      textAlign: TextAlign.start,
      style: _buildTextStyle(),
      decoration: _buildInputDecoration(),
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
      filled: true,
      fillColor: Colors.white,
      labelText: labelText,
      labelStyle: AppTypography.label.copyWith(color: AppColors.outline),
      hintText: hintText,
      hintStyle: AppTypography.body.copyWith(color: AppColors.placeholder),
      helperText: helperText,
      helperStyle: AppTypography.label.copyWith(
        color: AppColors.onSurfaceVariant,
        fontSize: 11,
      ),
      helperMaxLines: 2,
      errorText: errorText,
      errorStyle: AppTypography.label.copyWith(
        color: AppColors.error,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      errorMaxLines: errorMaxLines ?? 2,
      suffixText: suffixText,
      suffixStyle: AppTypography.label.copyWith(
        color: AppColors.outline,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(icon, color: AppColors.outline, size: 20),
      suffixIcon: _buildSuffixIcon(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.error, width: 2),
      ),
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
}
