import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';

class DespesaHelpers {
  DespesaHelpers._();

  static IconData getIconForCategoria(String categoria) {
    switch (categoria) {
      case 'Transporte':
        return Icons.directions_car;
      case 'Alimentação':
        return Icons.restaurant;
      case 'Saúde':
        return Icons.medical_services;
      case 'Lazer':
        return Icons.movie;
      case 'Moradia':
        return Icons.home;
      default:
        return Icons.receipt_long;
    }
  }

  static Color getColorForCategoria(String categoria) {
    switch (categoria) {
      case 'Transporte':
        return AppColors.surfaceContainerHigh;
      case 'Alimentação':
        return AppColors.errorContainer;
      case 'Saúde':
        return AppColors.secondaryContainer;
      case 'Lazer':
        return AppColors.tertiaryContainer;
      case 'Moradia':
        return AppColors.primaryContainer;
      default:
        return AppColors.surfaceContainer;
    }
  }

  static Color getIconColorForCategoria(String categoria) {
    switch (categoria) {
      case 'Alimentação':
        return AppColors.onErrorContainer;
      case 'Saúde':
        return AppColors.onSecondaryContainer;
      default:
        return AppColors.onSurfaceVariant;
    }
  }
}
