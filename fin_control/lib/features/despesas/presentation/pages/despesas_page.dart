import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_expense_card.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_form_sheet.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_sections.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_summary_card.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';

class DespesasPage extends ConsumerStatefulWidget {
  const DespesasPage({super.key});

  @override
  ConsumerState<DespesasPage> createState() => _DespesasPageState();
}

class _DespesasPageState extends ConsumerState<DespesasPage>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _buscaCtrl = TextEditingController();
  bool _mostrarTodas = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmarDelete(String id) async {
    final confirmed = await context.showDeleteConfirmationBottomSheet(
      itemName: 'despesa',
    );
    if (!confirmed || !mounted) return;

    try {
      await ref.read(despesasMesProvider.notifier).deletarDespesa(id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
      }
    }
  }

  void _showFormModal({Despesa? despesa}) {
    context.showAppBottomSheet<void>(
      title: despesa != null ? 'Editar Despesa' : 'Nova Despesa',
      child: DespesaFormSheet(
        despesa: despesa,
        onSave: () => ref.read(despesasMesProvider.notifier).recarregar(),
        onDelete: despesa != null ? () => _confirmarDelete(despesa.id) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final despesasAsync = ref.watch(despesasMesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ClinicalAppBar(
        title: 'Gestão de Despesas',
        showBackButton: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_outlined, color: AppColors.onSurface),
            tooltip: 'Categorias de Despesa',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.despesasCategorias),
          ),
        ],
      ),
      body: despesasAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  mensagemAmigavel(error),
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(color: AppColors.error),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () =>
                      ref.read(despesasMesProvider.notifier).recarregar(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
        data: (uiState) => _buildContent(context, uiState),
      ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: () => _showFormModal(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: AppColors.onPrimary),
      ),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 1),
    );
  }

  Widget _buildContent(BuildContext context, DespesasMesState uiState) {
    final categoriasAsync = ref.watch(categoriasDespesaProvider);
    final categorias = categoriasAsync.value ?? const [];

    final listaExibicao = _mostrarTodas
        ? uiState.despesasFiltradas
        : uiState.despesasFiltradas.take(5).toList();

    return RefreshIndicator(
      onRefresh: () => ref.read(despesasMesProvider.notifier).recarregar(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Fundo maior: o último item rola acima do botão "+" (FAB).
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DespesaPeriodoSelector(
              mesSelecionado: uiState.mesReferencia,
              onMesChanged: (novoMes) =>
                  ref.read(despesasMesProvider.notifier).selecionarMes(novoMes),
            ),
            const SizedBox(height: 16),
            DespesaSummaryCard(
              mes: uiState.mesReferencia,
              totalMes: uiState.totalMes,
              categoriaMaiorGasto: uiState.categoriaMaiorGasto,
              valorMaiorGasto: uiState.valorMaiorGasto,
              filtroAtivo: uiState.filtroAtivo,
              totalFiltrado: uiState.totaisFiltrados.total,
              quantidadeFiltrada: uiState.totaisFiltrados.quantidade,
            ),
            const SizedBox(height: 16),
            DespesaCategoriaChips(
              categorias: categorias,
              categoriaSelecionadaId: uiState.categoriaSelecionadaId,
              onCategoriaSelected: (catId) => ref
                  .read(despesasMesProvider.notifier)
                  .filtrarPorCategoria(catId),
            ),
            const SizedBox(height: 16),
            DespesaSearchBar(
              controller: _buscaCtrl,
              onChanged: (termo) =>
                  ref.read(despesasMesProvider.notifier).filtrarPorBusca(termo),
              onClear: () =>
                  ref.read(despesasMesProvider.notifier).filtrarPorBusca(''),
            ),
            const SizedBox(height: 16),
            const DespesaSmartHint(),
            const SizedBox(height: 24),
            if (uiState.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: ClinicalEmptyState(
                  message: 'Nenhuma despesa encontrada para este período.',
                ),
              )
            else
              DespesaListSection(
                itemCount: listaExibicao.length,
                isShowingAll: _mostrarTodas,
                showToggleButton: uiState.despesasFiltradas.length > 5,
                onVerTodas: () =>
                    setState(() => _mostrarTodas = !_mostrarTodas),
                itemBuilder: (i) => DespesaExpenseCard(
                  despesa: listaExibicao[i],
                  onEdit: () => _showFormModal(despesa: listaExibicao[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
