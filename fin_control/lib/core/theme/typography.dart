import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'colors.dart';

class AppTypography {
  static TextStyle get manrope =>
      GoogleFonts.manrope(color: AppColors.primaryText);

  static TextStyle get inter => GoogleFonts.inter(color: AppColors.primaryText);

  static TextStyle get display =>
      manrope.copyWith(fontSize: 42, fontWeight: FontWeight.bold);
  static TextStyle get headline =>
      manrope.copyWith(fontSize: 28, fontWeight: FontWeight.bold);
  static TextStyle get headlineSm =>
      manrope.copyWith(fontSize: 22, fontWeight: FontWeight.bold);
  static TextStyle get headlineXs =>
      manrope.copyWith(fontSize: 20, fontWeight: FontWeight.bold);

  static TextStyle get titleLg =>
      inter.copyWith(fontSize: 18, fontWeight: FontWeight.w600);
  static TextStyle get title =>
      inter.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
  static TextStyle get titleSm =>
      inter.copyWith(fontSize: 15, fontWeight: FontWeight.w600);
  static TextStyle get body =>
      inter.copyWith(fontSize: 14, fontWeight: FontWeight.normal);
  static TextStyle get bodySm =>
      inter.copyWith(fontSize: 13, fontWeight: FontWeight.normal);
  static TextStyle get label =>
      inter.copyWith(fontSize: 12, fontWeight: FontWeight.w500);
  static TextStyle get labelSm =>
      inter.copyWith(fontSize: 11, fontWeight: FontWeight.w500);
  static TextStyle get labelXs =>
      inter.copyWith(fontSize: 10, fontWeight: FontWeight.w500);
}
