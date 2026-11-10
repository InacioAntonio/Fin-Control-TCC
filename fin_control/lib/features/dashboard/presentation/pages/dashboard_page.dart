import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/shared/widgets/organisms/header_profile_organism.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/loading_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/error_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/acoes_rapidas_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/ultimos_plantoes_section.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage>
    with AutomaticKeepAliveClientMixin {
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
  final _signOut = getIt<SignOutUseCase>();
  final _refreshNotifier = ValueNotifier<int>(0);
  Usuario? _usuario;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _carregarUsuario();
  }

  Future<void> _carregarUsuario() async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) {
      if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      return;
    }
    if (mounted) setState(() => _usuario = usuario);
  }

  Future<void> _handleLogout() async {
    final confirmed = await context.showConfirmation(
      title: 'Sair do aplicativo?',
      description:
          'Tem certeza que deseja sair? Você precisará fazer login novamente para acessar suas informações.',
      confirmText: 'Sair',
    );

    if (confirmed && mounted) {
      await _signOut();
      if (mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
      }
    }
  }

  @override
  void dispose() {
    _refreshNotifier.dispose();
    super.dispose();
  }

  void _abrirRegistrarPlantao() => context.showAppBottomSheet<void>(
        title: 'Registrar Plantão',
        child: RegistrarPlantaoSheet(
          onSalvo: () {
            ref.invalidate(resumoHomeProvider);
            ref.invalidate(financeiroDashboardProvider);
            ref.invalidate(plantoesPendentesProvider);
            _refreshNotifier.value++;
          },
        ),
      );

  Widget _buildDashboardContent(ResumoFinanceiroEntity resumo) {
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
          AcoesRapidasSection(
            onRegistrarPlantao: _abrirRegistrarPlantao,
            onRegistrarDespesa: () =>
                Navigator.of(context).pushNamed(AppRoutes.despesas),
            onVerRelatorios: () =>
                Navigator.of(context).pushNamed(AppRoutes.relatorios),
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
    final resumoAsync = ref.watch(resumoHomeProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          switch (resumoAsync) {
            AsyncError(:final error) => ErrorView(
                message: mensagemAmigavel(error),
                onRetry: () =>
                    ref.read(resumoHomeProvider.notifier).recarregar(),
              ),
            AsyncData(:final value) => _buildDashboardContent(value),
            AsyncLoading(:final error?) => ErrorView(
                message: mensagemAmigavel(error),
                onRetry: () =>
                    ref.read(resumoHomeProvider.notifier).recarregar(),
              ),
            _ => const LoadingView(),
          },
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: HeaderProfileOrganism(
              usuario: _usuario,
              onLogout: _handleLogout,
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 0),
    );
  }
}
