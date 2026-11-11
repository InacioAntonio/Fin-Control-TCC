import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/features/relatorios/presentation/providers/relatorios_providers.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/error_view.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/filtros_section.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/loading_view.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/tabela_itens_section.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

class RelatoriosPage extends ConsumerWidget {
  const RelatoriosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final relatoriosAsync = ref.watch(relatoriosProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const ClinicalAppBar(title: 'Relatórios', showBackButton: true),
      body: relatoriosAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: mensagemAmigavel(error),
          onRetry: () => ref.read(relatoriosProvider.notifier).recarregar(),
        ),
        data: (uiState) => _buildContent(context, ref, uiState),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    RelatoriosUiState uiState,
  ) {
    final notifier = ref.read(relatoriosProvider.notifier);

    return RefreshIndicator(
      onRefresh: notifier.recarregar,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FiltrosSection(
              mesSelecionado: uiState.mesSelecionado,
              onMesChanged: notifier.selecionarMes,
            ),
            const SizedBox(height: 24),
            // LEI 4: os cards de resumo ficam visíveis mesmo zerados; só a
            // região de detalhamento vira ClinicalEmptyState.
            ResumoCardsSection(
              relatorioDespesas: uiState.relatorioDespesas,
              relatorioPlantoes: uiState.relatorioPlantoes,
              saldo: uiState.saldo,
              mes: uiState.mesSelecionado,
            ),
            const SizedBox(height: 24),
            if (uiState.isEmpty)
              const ClinicalEmptyState(
                message: 'Nenhum registro encontrado para este período.',
              )
            else
              TabelaItensSection(relatorio: uiState.relatorioDespesas),
          ],
        ),
      ),
    );
  }
}
