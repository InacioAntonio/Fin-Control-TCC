import 'package:fin_control/core/theme/spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/reactive/financeiro_sync_bridge.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/service_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipo_servico_sheet.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

class TiposServicoTab extends ConsumerWidget {
  final bool enableNavigationToPendentes;

  const TiposServicoTab({super.key, this.enableNavigationToPendentes = true});

  void _showFormModal(BuildContext context, WidgetRef ref, TipoServico? tipo) {
    context.showAppBottomSheet<void>(
      title: tipo != null ? 'Editar Serviço' : 'Novo Serviço',
      child: TipoServicoSheet(
        tipoServico: tipo,
        onSave: () => notificarMutacaoFinanceira(ref),
      ),
    );
  }

  void _showRegistrarPlantaoModal(
    BuildContext context,
    WidgetRef ref,
    TipoServico tipo,
  ) {
    context.showAppBottomSheet<void>(
      title: 'Registrar Plantão',
      subtitle: tipo.nome,
      child: RegistrarPlantaoSheet(
        tipoServico: tipo,
        onSalvo: () => notificarMutacaoFinanceira(ref),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String id) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(tiposServicoProvider.notifier).deletar(id);
      notificarMutacaoFinanceira(ref);
    } catch (_) {
      messenger.mostrarErro(
        'Não foi possível remover o serviço. Tente novamente.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiposAsync = ref.watch(tiposServicoProvider);

    return tiposAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (erro, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Erro ao carregar serviços',
              style: AppTypography.body.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(tiposServicoProvider.notifier).recarregar(),
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
      data: (tipos) {
        return Stack(
          children: [
            if (tipos.isEmpty)
              Center(
                child: Text(
                  'Nenhum serviço encontrado.',
                  style: AppTypography.body.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              )
            else
              RefreshIndicator(
                onRefresh: () =>
                    ref.read(tiposServicoProvider.notifier).recarregar(),
                child: ListView.builder(
                  padding: AppSpacing.listaComFab,
                  itemCount: tipos.length,
                  itemBuilder: (_, i) => ServiceCard(
                    tipoServico: tipos[i],
                    onEdit: () => _showFormModal(context, ref, tipos[i]),
                    onDelete: () => _delete(context, ref, tipos[i].id),
                    onRegistrarPlantao: () =>
                        _showRegistrarPlantaoModal(context, ref, tipos[i]),
                    onVerPendentes: enableNavigationToPendentes
                        ? () => Navigator.pushNamed(
                            context,
                            AppRoutes.plantoesPendentes,
                            arguments: tipos[i],
                          ).then((_) => notificarMutacaoFinanceira(ref))
                        : null,
                  ),
                ),
              ),
            Positioned(
              right: 24,
              bottom: 24,
              child: FloatingActionButton.small(
                onPressed: () => _showFormModal(context, ref, null),
                backgroundColor: AppColors.primary,
                child: const Icon(Icons.add, color: AppColors.onPrimary),
              ),
            ),
          ],
        );
      },
    );
  }
}
