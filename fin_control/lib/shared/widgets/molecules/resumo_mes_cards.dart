import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:flutter/material.dart';

/// Um card de resumo do mês (título com ícone, valor e uma linha de apoio).
class ResumoMesCard extends StatelessWidget {
  final String titulo;
  final String valor;
  final String subtitulo;
  final IconData icone;
  final Color cor;

  const ResumoMesCard({
    super.key,
    required this.titulo,
    required this.valor,
    required this.subtitulo,
    required this.icone,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: cor.withValues(alpha: 0.2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, size: 20, color: cor),
            const SizedBox(width: 8),
            // Expanded: o título quebra a linha em vez de estourar a largura.
            Expanded(
              child: Text(
                titulo,
                style: AppTypography.label.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Valor alto (ex.: R$ 123.456,78) diminui um pouco em vez de quebrar.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            valor,
            maxLines: 1,
            style: AppTypography.headlineSm.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
        ),
        Text(
          subtitulo,
          style: AppTypography.label.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

/// Dois [ResumoMesCard] lado a lado, sempre com a mesma altura.
class ResumoMesCardsPar extends StatelessWidget {
  final ResumoMesCard esquerda;
  final ResumoMesCard direita;

  const ResumoMesCardsPar({
    super.key,
    required this.esquerda,
    required this.direita,
  });

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: esquerda),
        const SizedBox(width: 12),
        Expanded(child: direita),
      ],
    ),
  );
}
