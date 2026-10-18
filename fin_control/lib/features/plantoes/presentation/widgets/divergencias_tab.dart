import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/reactive/financeiro_sync_bridge.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/contestar_divergencia_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_error_view.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_item_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_search_bar.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_total_card.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

class DivergenciasTab extends ConsumerStatefulWidget {
  const DivergenciasTab({super.key});

  @override
  ConsumerState<DivergenciasTab> createState() => _DivergenciasTabState();
}

class _DivergenciasTabState extends ConsumerState<DivergenciasTab> {
  final _searchCtrl = TextEditingController();
  final _currencyFmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    ref.read(divergenciasProvider.notifier).filtrar(_searchCtrl.text);
  }

  void _contestar(Servico servico) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContestarDivergenciaSheet(servico: servico),
    );
  }

  void _verDetalhes(Servico servico) {
    Navigator.pushNamed(
      context,
      AppRoutes.registrarRecebimento,
      arguments: servico,
    ).then((_) => notificarMutacaoFinanceira(ref));
  }

  @override
  Widget build(BuildContext context) {
    final divergenciasAsync = ref.watch(divergenciasProvider);

    return divergenciasAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (erro, _) => DivergenciaErrorView(
        onRetry: () => ref.read(divergenciasProvider.notifier).recarregar(),
      ),
      data: (state) {
        if (state.isEmpty) {
          final busca = state.busca;
          return Column(
            children: [
              DivergenciaSearchBar(controller: _searchCtrl),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () =>
                      ref.read(divergenciasProvider.notifier).recarregar(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 60),
                      ClinicalEmptyState(
                        icon: Icons.check_circle_outline_rounded,
                        message: busca.isNotEmpty
                            ? 'Nenhum resultado para "$busca"'
                            : 'Nenhuma divergência encontrada.\nValores recebidos conferem com o esperado.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        final filtradas = state.filtradas;
        final totalDivergente = state.totalDivergente;

        return Column(
          children: [
            DivergenciaSearchBar(controller: _searchCtrl),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () =>
                    ref.read(divergenciasProvider.notifier).recarregar(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  children: [
                    DivergenciaTotalCard(
                      totalFormatado: _currencyFmt.format(totalDivergente),
                      quantidadeAfetados: filtradas.length,
                    ),
                    const SizedBox(height: 16),
                    ...filtradas.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: DivergenciaItemCard(
                          servico: s,
                          onContestar: () => _contestar(s),
                          onDetalhes: () => _verDetalhes(s),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
