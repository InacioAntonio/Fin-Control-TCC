import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

/// Modal de confirmação padrão do sistema.
/// Design baseado no Clinical Sanctuary Aesthetic.
class ConfirmationModal extends StatelessWidget {
  final String title;
  final String description;
  final String confirmText;
  final String cancelText;
  final IconData icon;
  final Color iconBackgroundColor;
  final Color iconColor;
  final Color confirmButtonColor;
  final Color confirmTextColor;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const ConfirmationModal({
    super.key,
    required this.title,
    required this.description,
    required this.confirmText,
    this.cancelText = 'Cancelar',
    required this.icon,
    required this.iconBackgroundColor,
    required this.iconColor,
    required this.confirmButtonColor,
    required this.confirmTextColor,
    required this.onConfirm,
    required this.onCancel,
  });

  /// Factory para modal de exclusão (destructivo)
  factory ConfirmationModal.delete({
    required String itemName,
    required VoidCallback onConfirm,
    required VoidCallback onCancel,
  }) {
    return ConfirmationModal(
      title: 'Excluir $itemName?',
      description:
          'Tem certeza que deseja remover esta $itemName? Esta ação não poderá ser desfeita e os dados serão removidos permanentemente.',
      confirmText: 'Excluir',
      icon: Icons.delete_forever,
      iconBackgroundColor: AppColors.errorContainer,
      iconColor: AppColors.error,
      confirmButtonColor: AppColors.error,
      confirmTextColor: AppColors.onError,
      onConfirm: onConfirm,
      onCancel: onCancel,
    );
  }

  /// Factory para modal de confirmação genérica
  factory ConfirmationModal.confirm({
    required String title,
    required String description,
    String confirmText = 'Confirmar',
    required VoidCallback onConfirm,
    required VoidCallback onCancel,
  }) {
    return ConfirmationModal(
      title: title,
      description: description,
      confirmText: confirmText,
      icon: Icons.help_outline,
      iconBackgroundColor: AppColors.primaryContainer,
      iconColor: AppColors.primary,
      confirmButtonColor: AppColors.primary,
      confirmTextColor: AppColors.onPrimary,
      onConfirm: onConfirm,
      onCancel: onCancel,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.outlineVariant.withValues(alpha: 0.3),
                  blurRadius: 32,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Ícone
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: iconBackgroundColor.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          color: iconColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Título
                      Text(
                        title,
                        style: AppTypography.headlineSm.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      // Descrição
                      Text(
                        description,
                        style: AppTypography.body.copyWith(
                          fontSize: 14,
                          color: AppColors.onSurfaceVariant,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                // Botões
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    children: [
                      // Botão primário
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: onConfirm,
                          style: FilledButton.styleFrom(
                            backgroundColor: confirmButtonColor,
                            foregroundColor: confirmTextColor,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(
                            icon == Icons.delete_forever
                                ? Icons.delete
                                : Icons.check,
                            size: 18,
                          ),
                          label: Text(
                            confirmText,
                            style: AppTypography.label.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Botão secundário
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: onCancel,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: BorderSide(
                              color: AppColors.outlineVariant.withValues(
                                alpha: 0.5,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            cancelText,
                            style: AppTypography.label.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Gradient decorativo na parte inferior
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        confirmButtonColor.withValues(alpha: 0.4),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 1.0],
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Extension para facilitar o uso do modal
extension ConfirmationModalExtension on BuildContext {
  Future<bool> showDeleteConfirmation({
    required String itemName,
  }) async {
    final result = await showDialog<bool>(
      context: this,
      barrierDismissible: false,
      builder: (context) => ConfirmationModal.delete(
        itemName: itemName,
        onConfirm: () => Navigator.of(context).pop(true),
        onCancel: () => Navigator.of(context).pop(false),
      ),
    );
    return result ?? false;
  }

  Future<bool> showConfirmation({
    required String title,
    required String description,
    String confirmText = 'Confirmar',
  }) async {
    final result = await showDialog<bool>(
      context: this,
      barrierDismissible: false,
      builder: (context) => ConfirmationModal.confirm(
        title: title,
        description: description,
        confirmText: confirmText,
        onConfirm: () => Navigator.of(context).pop(true),
        onCancel: () => Navigator.of(context).pop(false),
      ),
    );
    return result ?? false;
  }
}
