import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildIconContainer(),
        const SizedBox(height: 24),
        _buildTitle(),
        const SizedBox(height: 8),
        _buildSubtitle(),
      ],
    );
  }

  Widget _buildIconContainer() {
    return Container(
      width: 64,
      height: 64,
      decoration: _buildIconDecoration(),
      child: const Icon(
        Icons.account_balance_wallet,
        size: 32,
        color: AppColors.primary,
      ),
    );
  }

  BoxDecoration _buildIconDecoration() {
    return BoxDecoration(
      color: AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: AppColors.onSurface.withValues(alpha: 0.06),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  Widget _buildTitle() {
    return Text(
      'FinControl',
      style: AppTypography.headline.copyWith(
        color: AppColors.primary,
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildSubtitle() {
    return Text(
      'Bem-vindo ao seu controle financeiro.',
      style: AppTypography.body.copyWith(
        color: AppColors.onSurfaceVariant,
        fontSize: 14,
      ),
      textAlign: TextAlign.center,
    );
  }
}
