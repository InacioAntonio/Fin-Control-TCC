import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_resumo_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_skeleton_card.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

/// Seção "Últimos plantões" 100% presentacional: recebe dados e callbacks.
/// O estado (loading/erro/dados) é decidido pela Page via `AsyncValue`.
class UltimosPlantoesSection extends StatelessWidget {
  final List<Servico> plantoes;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onVerTodos;

  const UltimosPlantoesSection({
    super.key,
    required this.plantoes,
    required this.onRetry,
    required this.onVerTodos,
    this.isLoading = false,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ÚLTIMOS PLANTÕES',
              style: AppTypography.label.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            TextButton(onPressed: onVerTodos, child: const Text('Ver todos →')),
          ],
        ),
        const SizedBox(height: 12),
        if (isLoading)
          Column(children: List.generate(3, (_) => const PlantaoSkeletonCard()))
        else if (errorMessage != null)
          _buildError()
        else if (plantoes.isEmpty)
          const ClinicalEmptyState(
            message: 'Nenhum plantão registrado ainda',
            icon: Icons.event_note_outlined,
          )
        else
          Column(
            children: plantoes
                .map((p) => PlantaoResumoCard(servico: p))
                .toList(),
          ),
      ],
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 32),
          const SizedBox(height: 8),
          Text(
            errorMessage!,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.error),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}
