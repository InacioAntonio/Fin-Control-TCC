import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipos_servico_tab.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencias_tab.dart';

class ServicosPage extends StatelessWidget {
  const ServicosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          centerTitle: false,
          title: Text(
            'Cadastros',
            style: AppTypography.headline.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.onSurface),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.onSurfaceVariant,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Serviços'),
              Tab(text: 'Divergências'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [TiposServicoTab(), DivergenciasTab()],
        ),
        bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 3),
      ),
    );
  }
}
