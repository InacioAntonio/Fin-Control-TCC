import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipos_servico_tab.dart';
import 'package:fin_control/features/despesas/presentation/widgets/categorias_tab.dart';

class ServicosPage extends StatelessWidget {
  const ServicosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          title: Text(
            'Cadastros',
            style: AppTypography.headline.copyWith(fontSize: 20),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.onSurfaceVariant,
            indicatorColor: AppColors.primary,
            tabs: const [
              Tab(text: 'Serviços'),
              Tab(text: 'Categorias'),
            ],
          ),
        ),
        body: TabBarView(
          children: [const TiposServicoTab(), const CategoriasTab()],
        ),
        bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 3),
      ),
    );
  }
}
