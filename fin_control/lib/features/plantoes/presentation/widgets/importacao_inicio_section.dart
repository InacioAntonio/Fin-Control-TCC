import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/spacing.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/atoms/primary_gradient_button.dart';
import 'package:flutter/material.dart';

/// Etapa 0 da importação: os dois atalhos (RF-02) e o que a planilha precisa
/// ter. Puro: recebe os callbacks da página.
class ImportacaoInicioSection extends StatelessWidget {
  final VoidCallback onEscolherPlanilha;
  final VoidCallback? onBaixarModelo;
  final bool baixandoModelo;

  const ImportacaoInicioSection({
    super.key,
    required this.onEscolherPlanilha,
    required this.onBaixarModelo,
    this.baixandoModelo = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.tela),
      children: [
        Text(
          'Traga os plantões que você já tem numa planilha',
          style: AppTypography.headlineSm.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: 8),
        Text(
          'Use a sua planilha (.xlsx ou .csv) ou o modelo do app. Antes de '
          'gravar, você confere tudo o que vai entrar.',
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        PrimaryGradientButton(
          label: 'Escolher planilha',
          onPressed: onEscolherPlanilha,
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: baixandoModelo ? null : onBaixarModelo,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.outlineVariant),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: baixandoModelo
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            label: Text(
              'Baixar planilha modelo',
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('O que a planilha precisa ter', style: AppTypography.title),
              const SizedBox(height: 12),
              const _Requisito(
                titulo: 'Data, local e valor de cada plantão',
                detalhe:
                    'Reconhecemos nomes como Hospital, Unidade ou Local, e '
                    'Valor ou Honorário, em qualquer ordem.',
              ),
              const _Requisito(
                titulo: 'Recebido e glosa, se tiver',
                detalhe: 'Viram os pagamentos do plantão.',
              ),
              const _Requisito(
                titulo: 'Locais novos são cadastrados sozinhos',
                detalhe: 'A revisão mostra quais serão criados.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Requisito extends StatelessWidget {
  final String titulo;
  final String detalhe;

  const _Requisito({required this.titulo, required this.detalhe});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check_circle_outline,
              size: 18,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: AppTypography.body),
                Text(
                  detalhe,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
