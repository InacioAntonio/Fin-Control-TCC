import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'dart:ui';

class HeaderProfileOrganism extends StatelessWidget {
  const HeaderProfileOrganism({super.key});

  @override
  Widget build(BuildContext context) {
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
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.15)),
                        image: const DecorationImage(
                          image: NetworkImage(
                            'https://lh3.googleusercontent.com/aida-public/AB6AXuCkFXu5UseDKpmEVg7fOnrVIvO8dKTXNZZA-74mbOu-UUq8pNTHF1VDhx0lhArG_qxB1p7wZIiW7TH60TtO_8CGfpAsiA3VggXd6i6VJi8g1Ty3QowvEsPMq-ifMKDB-fe9fWU2oyZRTtQTvTK5SpUNqCNoOE30kFApW9WrSFqx2axyoplTZrBntvdcNh23GoupTdXHy9x6JvH3AJSNV1ABouRJxco7PS0POTcefA_lLTqWM-HhvKH0wv4JC5OXCJdb-4X5acMEydb4'
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Olá,',
                          style: AppTypography.body.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Dra. Silva',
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
                Material(
                  color: AppColors.surfaceContainerLow,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: () {},
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.notifications_outlined,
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
}
