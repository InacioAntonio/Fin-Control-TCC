import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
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
import 'package:fin_control/features/dashboard/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/acoes_rapidas_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/ultimos_plantoes_section.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}
class _DashboardPageState extends State<DashboardPage>
    with AutomaticKeepAliveClientMixin {
  final _controller = getIt<DashboardController>();
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
  final _refreshNotifier = ValueNotifier<int>(0);
  Usuario? _usuario;
  @override
  bool get wantKeepAlive => true;
  @override
  void initState() {
    super.initState();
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
    if (_controller.state is DashboardStateLoading || !_controller.dadosPertencem(usuario.id)) {
      await _controller.carregarResumo(usuario.id);
    }
  }
  @override
  void dispose() {
    _controller.removeUniqueListener(_onStateChanged);
    _refreshNotifier.dispose();
    super.dispose();
  }
  void _onStateChanged() { if (mounted) setState(() {}); }
  void _abrirRegistrarPlantao() => context.showAppBottomSheet<void>(
    title: 'Registrar Plantão',
    child: RegistrarPlantaoSheet(
      onSalvo: () { _verificarECarregarDados(); _refreshNotifier.value++; },
    ),
  );
  Widget _buildDashboardContent(ResumoFinanceiroEntity resumo) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 140, bottom: 120, left: 24, right: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ResumoCardsSection(resumo: resumo),
          const SizedBox(height: 24),
          AcoesRapidasSection(
            onRegistrarPlantao: _abrirRegistrarPlantao,
            onRegistrarDespesa: () => Navigator.of(context).pushNamed(AppRoutes.despesas),
            onVerRelatorios: () => Navigator.of(context).pushNamed(AppRoutes.relatorios),
          ),
          const SizedBox(height: 24),
          if (_usuario != null)
            UltimosPlantoesSection(
              repository: getIt<IServicoRepository>(),
              usuario: _usuario!,
              refreshNotifier: _refreshNotifier,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(children: [
        switch (_controller.state) {
          DashboardStateLoading() => const LoadingView(),
          DashboardStateFailure(:final message) => ErrorView(message: message, onRetry: _verificarECarregarDados),
          DashboardStateEmpty() => _buildDashboardContent(const ResumoFinanceiroEntity.empty()),
          DashboardStateSuccess(:final resumo) => _buildDashboardContent(resumo),
        },
        const Positioned(top: 0, left: 0, right: 0, child: HeaderProfileOrganism()),
      ]),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 0),
    );
  }
}
