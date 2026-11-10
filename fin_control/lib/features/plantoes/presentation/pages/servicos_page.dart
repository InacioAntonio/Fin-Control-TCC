import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipos_servico_tab.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencias_tab.dart';

class ServicosPage extends StatefulWidget {
  const ServicosPage({super.key});

  @override
  State<ServicosPage> createState() => _ServicosPageState();
}

class _ServicosPageState extends State<ServicosPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        title: ListenableBuilder(
          listenable: _tabController,
          builder: (context, _) {
            final titulo = _tabController.index == 0
                ? 'Serviços'
                : 'Divergências';
            return Text(
              titulo,
              style: AppTypography.headline.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.onSurfaceVariant,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Serviços'),
            Tab(text: 'Divergências'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [TiposServicoTab(), DivergenciasTab()],
      ),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 3),
    );
  }
}
