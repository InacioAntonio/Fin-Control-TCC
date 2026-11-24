import 'package:fin_control/core/theme/spacing.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/despesas/presentation/widgets/add_categoria_sheet.dart';
import 'package:fin_control/features/despesas/presentation/widgets/categoria_item_card.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

class CategoriasPage extends ConsumerWidget {
  const CategoriasPage({super.key});

  void _showAddModal(BuildContext context) {
    context.showAppBottomSheet<void>(
      title: 'Nova Categoria',
      child: const AddCategoriaSheet(),
    );
  }

  Future<void> _confirmarDelete(
    BuildContext context,
    WidgetRef ref,
    CategoriaDespesa categoria,
  ) async {
    final confirmed = await context.showDeleteConfirmationBottomSheet(
      itemName: 'categoria "${categoria.nome}"',
    );
    if (confirmed) {
      try {
        await ref
            .read(categoriasDespesaProvider.notifier)
            .deletarCategoria(categoria.id);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).mostrarErro(mensagemAmigavel(e));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriasAsync = ref.watch(categoriasDespesaProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const ClinicalAppBar(title: 'Categorias', showBackButton: true),
      body: categoriasAsync.when(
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
                      ref.read(categoriasDespesaProvider.notifier).recarregar(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
        data: (categorias) {
          if (categorias.isEmpty) {
            return const Center(
              child: ClinicalEmptyState(
                message: 'Nenhuma categoria encontrada.',
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(categoriasDespesaProvider.notifier).recarregar(),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.listaComFab,
              itemCount: categorias.length,
              itemBuilder: (context, index) {
                final cat = categorias[index];
                return CategoriaItemCard(
                  categoria: cat,
                  onDelete: () => _confirmarDelete(context, ref, cat),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddModal(context),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: AppColors.onPrimary),
      ),
    );
  }
}
