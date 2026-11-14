import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/financeiro_loading_view.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/saldo_mes_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/graficos_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/meta_economia_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/financeiro_error_view.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/definir_meta_sheet.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

class FinanceiroDashboardPage extends ConsumerWidget {
  const FinanceiroDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(financeiroDashboardProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const ClinicalAppBar(title: 'Financeiro', showBackButton: false),
      body: switch (dashboardAsync) {
        AsyncError(:final error) => FinanceiroErrorView(
          message: mensagemAmigavel(error),
          onRetry: () =>
              ref.read(financeiroDashboardProvider.notifier).recarregar(),
        ),
        AsyncData(:final value) => _buildDashboardContent(context, ref, value),
        AsyncLoading(:final error?) => FinanceiroErrorView(
          message: mensagemAmigavel(error),
          onRetry: () =>
              ref.read(financeiroDashboardProvider.notifier).recarregar(),
        ),
        _ => const FinanceiroLoadingView(),
      },
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 4),
    );
  }

  Widget _buildDashboardContent(
    BuildContext context,
    WidgetRef ref,
    FinanceiroDashboardUiState uiState,
  ) {
    final data = uiState.data;
    final notifier = ref.read(financeiroDashboardProvider.notifier);

    return RefreshIndicator(
      onRefresh: notifier.recarregar,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SaldoMesSection(
              totalReceitas: data.totalReceitas,
              totalDespesas: data.totalDespesas,
              saldo: data.saldo,
              mes: uiState.mes,
              ano: uiState.ano,
              onMesAnterior: notifier.irParaMesAnterior,
              onProximoMes: uiState.podeAvancarMes
                  ? notifier.irParaProximoMes
                  : null,
            ),
            const SizedBox(height: 20),
            if (uiState.semMovimentacao)
              _buildGraficosEmptyState()
            else
              GraficosSection(
                despesasPorCategoria: data.despesasPorCategoria,
                receitasPorHospital: data.receitasPorHospital,
              ),
            const SizedBox(height: 20),
            MetaEconomiaSection(
              metas: data.metas,
              economiaAtual: data.saldo,
              onNova: () => _abrirSheetMeta(context),
              onEditar: (meta) => _abrirSheetMeta(context, meta: meta),
              onExcluir: (meta) => _confirmarExclusao(context, ref, meta),
            ),
          ],
        ),
      ),
    );
  }

  void _abrirSheetMeta(BuildContext context, {MetaEconomia? meta}) {
    context.showAppBottomSheet<void>(
      title: meta != null ? 'Editar Meta' : 'Nova Meta',
      child: DefinirMetaSheet(
        metaId: meta?.id,
        valorMetaAtual: meta?.valorMeta,
        percentualAlertaAtual: meta?.percentualAlerta,
        nomeAtual: meta?.nome,
      ),
    );
  }

  Future<void> _confirmarExclusao(
    BuildContext context,
    WidgetRef ref,
    MetaEconomia meta,
  ) async {
    final confirmado = await context.showDeleteConfirmationBottomSheet(
      itemName: 'meta "${meta.nome}"',
    );
    if (!confirmado) return;

    await ref.read(metaDeleteProvider.notifier).excluir(meta.id);
    final resultado = ref.read(metaDeleteProvider);
    if (resultado is AsyncError && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).mostrarErro(mensagemAmigavel(resultado.error));
    }
  }

  Widget _buildGraficosEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bar_chart_outlined,
            size: 48,
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            'Nenhuma movimentação neste mês',
            textAlign: TextAlign.center,
            style: AppTypography.title.copyWith(
              color: AppColors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Registre plantões ou despesas para ver o resumo dos gráficos.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
