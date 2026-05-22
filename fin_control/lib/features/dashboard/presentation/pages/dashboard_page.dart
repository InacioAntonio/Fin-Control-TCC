import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/shared/widgets/organisms/header_profile_organism.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/loading_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/error_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/empty_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/primary_cta_section.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/support_tables_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with AutomaticKeepAliveClientMixin {
  late final DashboardController _controller;
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller = getIt<DashboardController>();
    _controller.addUniqueListener(_onStateChanged);
    _verificarECarregarDados();
  }

  Future<void> _verificarECarregarDados() async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) {
      if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      return;
    }
    // Recarrega se estado é loading OU se os dados não pertencem ao usuário atual
    if (_controller.state is DashboardStateLoading ||
        !_controller.dadosPertencem(usuario.id)) {
      await _controller.carregarResumo(usuario.id);
    }
  }

  @override
  void dispose() {
    _controller.removeUniqueListener(_onStateChanged);
    // Não chama dispose no controller pois é singleton
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _abrirRegistrarPlantao(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          RegistrarPlantaoSheet(onSalvo: () => _verificarECarregarDados()),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Necessário para AutomaticKeepAliveClientMixin
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          _buildContent(),
          Positioned(top: 0, left: 0, right: 0, child: HeaderProfileOrganism()),
        ],
      ),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 0),
    );
  }

  Widget _buildContent() {
    return switch (_controller.state) {
      DashboardStateLoading() => const LoadingView(),
      DashboardStateFailure(:final message) => ErrorView(
        message: message,
        onRetry: _verificarECarregarDados,
      ),
      DashboardStateEmpty() => const EmptyView(),
      DashboardStateSuccess(:final resumo) => _buildSuccessContent(resumo),
    };
  }

  Widget _buildSuccessContent(resumo) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(
        top: 140,
        bottom: 120,
        left: 24,
        right: 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ResumoCardsSection(resumo: resumo),
          const SizedBox(height: 24),
          PrimaryCtaSection(onPressed: () => _abrirRegistrarPlantao(context)),
          const SizedBox(height: 24),
          const SupportTablesSection(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
