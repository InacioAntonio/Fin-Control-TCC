import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipos_servico_tab.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';

class TiposServicoPage extends StatelessWidget {
  const TiposServicoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        title: Text(
          'Serviços e Vínculos',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
      ),
      body: const TiposServicoTab(),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 2),
    );
  }
}
