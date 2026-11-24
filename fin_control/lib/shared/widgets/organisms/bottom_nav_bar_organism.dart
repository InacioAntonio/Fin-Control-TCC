import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'dart:ui';

class BottomNavBarOrganism extends StatelessWidget {
  final int currentIndex;

  const BottomNavBarOrganism({super.key, this.currentIndex = 0});

  void _onItemTapped(BuildContext context, int index) {
    if (index == currentIndex) return;

    // pushReplacementNamed é intencional: evita empilhamento de rotas na bottom
    // nav bar — o botão back não deve navegar entre tabs, apenas sair do app.
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
        break;
      case 1:
        Navigator.of(context).pushReplacementNamed(AppRoutes.despesas);
        break;
      case 2:
        Navigator.of(context).pushReplacementNamed(AppRoutes.plantoesPendentes);
        break;
      case 3:
        Navigator.of(context).pushReplacementNamed(AppRoutes.servicos);
        break;
      case 4:
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRoutes.financeiroDashboard);
        break;
      // NOTA: "Relatórios" foi removido da BottomNavBar por decisão de UX.
      // Acesso disponível apenas via botão "Ver Relatórios" no Dashboard.
      // Índices: 0=Home, 1=Despesas, 2=Plantões, 3=Serviços, 4=Financeiro
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom + 12,
            top: 12,
            left: 8,
            right: 8,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.8),
            border: Border(
              top: BorderSide(
                color: AppColors.outlineVariant.withValues(alpha: 0.1),
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.onSurface.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Row(
            children: [
              _buildNavItem(
                context: context,
                icon: Icons.home_outlined,
                label: 'Home',
                index: 0,
              ),
              _buildNavItem(
                context: context,
                icon: Icons.receipt_long_outlined,
                label: 'Despesas',
                index: 1,
              ),
              _buildNavItem(
                context: context,
                icon: Icons.local_hospital_outlined,
                label: 'Plantões',
                index: 2,
              ),
              _buildNavItem(
                context: context,
                icon: Icons.work_outline,
                label: 'Serviços',
                index: 3,
              ),
              _buildNavItem(
                context: context,
                icon: Icons.account_balance_wallet_outlined,
                label: 'Financeiro',
                index: 4,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required int index,
    bool hasBadge = false,
  }) {
    final isActive = index == currentIndex;

    // Expanded: os 5 itens dividem a largura por igual, em qualquer tela.
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onItemTapped(context, index),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: isActive
                ? BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  )
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      icon,
                      color: isActive ? AppColors.primary : AppColors.outline,
                      size: 24,
                    ),
                    if (hasBadge)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.surfaceContainerLowest,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                // Fonte grande (acessibilidade): o rótulo diminui em vez de
                // estourar a largura do item.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    style: AppTypography.label.copyWith(
                      color: isActive ? AppColors.primary : AppColors.outline,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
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
