import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';

class FinanceiroLoadingView extends StatelessWidget {
  const FinanceiroLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          _SkeletonBlock(height: 140, borderRadius: 16),
          const SizedBox(height: 16),
          _SkeletonBlock(height: 220, borderRadius: 12),
          const SizedBox(height: 16),
          _SkeletonBlock(height: 100, borderRadius: 12),
        ],
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  final double height;
  final double borderRadius;

  const _SkeletonBlock({required this.height, required this.borderRadius});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.outlineVariant.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}
