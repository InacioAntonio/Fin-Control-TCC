import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'dart:ui';

class HeaderProfileOrganism extends StatelessWidget {
  final Usuario? usuario;
  final VoidCallback? onLogout;

  const HeaderProfileOrganism({
    super.key,
    this.usuario,
    this.onLogout,
  });

  String _getPrimeiroNome(String nome) {
    final partes = nome.trim().split(' ');
    if (partes.isEmpty) return nome;
    return partes.first;
  }

  @override
  Widget build(BuildContext context) {
    final nome = usuario?.nome ?? 'Usuário';
    final avatarUrl = usuario?.avatarUrl;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          color: AppColors.surfaceContainerLow.withValues(alpha: 0.8),
          child: SafeArea(
            bottom: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
                      child: Row(
                        children: [
                          _buildAvatar(avatarUrl, nome),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Olá,',
                                style: AppTypography.body.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                _getPrimeiroNome(nome),
                                style: AppTypography.headlineSm.copyWith(
                                  color: AppColors.primary,
                                  fontSize: 20,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (onLogout != null)
                  Material(
                    color: AppColors.surfaceContainerLow,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: onLogout,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.logout_outlined,
                          color: AppColors.onSurfaceVariant,
                          size: 24,
                        ),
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

  Widget _buildAvatar(String? avatarUrl, String nome) {
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.15),
          ),
          image: DecorationImage(
            image: NetworkImage(avatarUrl),
            fit: BoxFit.cover,
            onError: (_, _) {},
          ),
        ),
      );
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
        color: AppColors.primary.withValues(alpha: 0.1),
      ),
      child: Center(
        child: Text(
          nome.isNotEmpty ? nome[0].toUpperCase() : '?',
          style: AppTypography.headlineSm.copyWith(
            color: AppColors.primary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
