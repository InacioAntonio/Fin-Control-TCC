import 'package:flutter/material.dart';

class AppShadows {
  static List<BoxShadow> get ambient => [
    BoxShadow(
      color: const Color(0xFF191C1D).withValues(alpha: 0.06),
      offset: const Offset(0, 8),
      blurRadius: 24,
      spreadRadius: 0,
    ),
  ];
}
