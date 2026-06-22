import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/shared/widgets/organisms/header_profile_organism.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/loading_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/error_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/empty_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/ultimos_plantoes_section.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with AutomaticKeepAliveClientMixin {
  late final DashboardController _controller;
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
  final _refreshNotifier = ValueNotifier<int>(0);
  Usuario? _usuario;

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
    if (mounted) setState(() => _usuario = usuario);
    // Recarrega se estado é loading OU se os dados não pertencem ao usuário atual
    if (_controller.state is DashboardStateLoading ||
        !_controller.dadosPertencem(usuario.id)) {
      await _controller.carregarResumo(usuario.id);
    }
  }

  @override
  void dispose() {
    _controller.removeUniqueListener(_onStateChanged);
    _refreshNotifier.dispose();
    // Não chama dispose no controller pois é singleton
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _abrirRegistrarPlantao(BuildContext context) {
    context.showAppBottomSheet(
      title: 'Registrar Plantão',
      child: RegistrarPlantaoSheet(
        onSalvo: () {
          _verificarECarregarDados();
          _refreshNotifier.value++;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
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
          _buildAcoesRapidas(),
          const SizedBox(height: 24),
          if (_usuario != null)
            UltimosPlantoesSection(
              repository: getIt<IServicoRepository>(),
              usuario: _usuario!,
              refreshNotifier: _refreshNotifier,
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildAcoesRapidas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'AÇÕES RÁPIDAS',
          style: AppTypography.label.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildAcaoButton(
                icon: Icons.add_circle_outline,
                label: 'Registrar\nNovo Plantão',
                onPressed: () => _abrirRegistrarPlantao(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildAcaoButton(
                icon: Icons.receipt_long_outlined,
                label: 'Registrar\nDespesa',
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.despesas),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildAcaoButton(
                icon: Icons.bar_chart_outlined,
                label: 'Ver\nRelatórios',
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.relatorios),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAcaoButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.label.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
