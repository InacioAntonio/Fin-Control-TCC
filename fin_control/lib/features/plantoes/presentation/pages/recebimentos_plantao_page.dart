import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/resumo_recebimentos.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_form_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_info_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_item.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/resumo_recebimentos_card.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

/// Recebimentos de um plantão: resumo, histórico de pagamentos e o botão para
/// lançar um novo. Substitui a antiga tela de "registrar recebimento" na mesma
/// rota (`AppRoutes.registrarRecebimento`).
class RecebimentosPlantaoPage extends ConsumerWidget {
  final Servico servico;

  const RecebimentosPlantaoPage({super.key, required this.servico});

  void _abrirFormulario(BuildContext context, {Recebimento? existente}) {
    context.showAppBottomSheet<void>(
      title: existente == null ? 'Novo pagamento' : 'Editar pagamento',
      child: RecebimentoFormSheet(servico: servico, existente: existente),
    );
  }

  Future<void> _excluir(
    BuildContext context,
    WidgetRef ref,
    Recebimento recebimento,
  ) async {
    final confirmou = await context.showDeleteConfirmation(
      itemName: 'pagamento',
      feminino: false,
    );
    if (!confirmou || !context.mounted) return;

    await ref.read(recebimentoAcoesProvider.notifier).excluir(recebimento);
    if (!context.mounted) return;
    final estado = ref.read(recebimentoAcoesProvider);
    final erro = estado.error;
    if (estado.hasError && erro != null) {
      ScaffoldMessenger.of(context).mostrarErro(mensagemAmigavel(erro));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recebimentosAsync = ref.watch(
      recebimentosDoPlantaoProvider(servico.id),
    );
    // Mantém o provider de ações vivo durante exclusões iniciadas desta tela.
    final ocupado = ref.watch(recebimentoAcoesProvider).isLoading;
    final cancelado = servico.status == StatusServico.cancelado;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const ClinicalAppBar(title: 'Recebimentos', showBackButton: true),
      body: recebimentosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (erro, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  mensagemAmigavel(erro),
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(color: AppColors.error),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => ref
                      .read(recebimentosDoPlantaoProvider(servico.id).notifier)
                      .recarregar(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
        data: (lancamentos) {
          final resumo = ResumoRecebimentos.calcular(
            esperado: servico.valorEsperado,
            cancelado: cancelado,
            lancamentos: lancamentos,
          );
          // PENDENTE vira ATRASADO por prazo (regra temporal do app).
          final status = resumo.status == StatusServico.pendente
              ? servico.statusEfetivo()
              : resumo.status;

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                RecebimentoInfoCard(servico: servico),
                const SizedBox(height: 16),
                ResumoRecebimentosCard(
                  esperado: servico.valorEsperado,
                  resumo: resumo,
                  status: status,
                ),
                const SizedBox(height: 24),
                Text(
                  'PAGAMENTOS',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 12),
                if (lancamentos.isEmpty)
                  const ClinicalEmptyState(
                    message: 'Nenhum pagamento registrado.',
                    icon: Icons.payments_outlined,
                  )
                else
                  for (final r in lancamentos)
                    RecebimentoItem(
                      recebimento: r,
                      onEditar: () => _abrirFormulario(context, existente: r),
                      onExcluir: () => unawaited(_excluir(context, ref, r)),
                    ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: (cancelado || ocupado)
                      ? null
                      : () => _abrirFormulario(context),
                  icon: const Icon(Icons.add),
                  label: Text(
                    cancelado ? 'Plantão cancelado' : 'Novo recebimento',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
