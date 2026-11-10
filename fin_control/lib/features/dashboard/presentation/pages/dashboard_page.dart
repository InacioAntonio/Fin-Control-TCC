import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/shared/widgets/organisms/header_profile_organism.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/presentation/providers/auth_providers.dart';
import 'package:fin_control/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/loading_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/error_view.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/acoes_rapidas_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/ultimos_plantoes_section.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _handleLogout() async {
    final confirmed = await context.showConfirmation(
      title: 'Sair do aplicativo?',
      description:
          'Tem certeza que deseja sair? Você precisará fazer login novamente para acessar suas informações.',
      confirmText: 'Sair',
    );

    if (confirmed && mounted) {
      await ref.read(usuarioAtualProvider.notifier).signOut();
      ref.invalidate(resumoHomeProvider);
      ref.invalidate(ultimosPlantoesProvider);
      ref.invalidate(financeiroDashboardProvider);
      // A navegação ao login é feita pelo ref.listen(usuarioAtualProvider).
    }
  }

  void _abrirRegistrarPlantao() => context.showAppBottomSheet<void>(
        title: 'Registrar Plantão',
        child: RegistrarPlantaoSheet(
          onSalvo: () {
            ref.invalidate(resumoHomeProvider);
            ref.invalidate(financeiroDashboardProvider);
            ref.invalidate(plantoesPendentesProvider);
            ref.invalidate(ultimosPlantoesProvider);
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
          _buildUltimosPlantoes(),
        ],
      ),
    );
  }

  Widget _buildUltimosPlantoes() {
    final async = ref.watch(ultimosPlantoesProvider);
    return UltimosPlantoesSection(
      plantoes: async.value ?? const [],
      isLoading: async.isLoading && !async.hasError,
      errorMessage: async.hasError ? mensagemAmigavel(async.error!) : null,
      onRetry: () => ref.read(ultimosPlantoesProvider.notifier).recarregar(),
      onVerTodos: () =>
          Navigator.of(context).pushNamed(AppRoutes.plantoesPendentes),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final usuario = ref.watch(usuarioAtualProvider);
    ref.listen(usuarioAtualProvider, (_, next) {
      if (next is AsyncData<Usuario?> && next.value == null) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
      }
    });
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
              usuario: usuario.value,
              onLogout: _handleLogout,
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 0),
    );
  }
}
