import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';

/// Um pagamento do histórico de um plantão. Widget puro: só dados e callbacks.
class RecebimentoItem extends StatelessWidget {
  final Recebimento recebimento;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;

  const RecebimentoItem({
    super.key,
    required this.recebimento,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    final r = recebimento;
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final data = r.dataPagamento == null
        ? 'Data não informada'
        : DateFormat('dd/MM/yyyy').format(r.dataPagamento!);
    final competencia = DateFormat(
      'MMM/yyyy',
      'pt_BR',
    ).format(r.competencia).replaceAll('.', '');
    final nf = (r.notaFiscal ?? '').trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$data · comp. $competencia',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (r.valorRecebido > 0) moeda.format(r.valorRecebido),
                    if (nf.isNotEmpty) 'NF $nf',
                  ].join(' · '),
                  style: AppTypography.title,
                ),
                if (r.temGlosa) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Glosa ${moeda.format(r.valorGlosa)} · '
                    '${r.situacaoGlosa == SituacaoGlosa.contestada ? 'Contestada' : 'Reconhecida'}',
                    style: AppTypography.body.copyWith(
                      color: r.situacaoGlosa == SituacaoGlosa.contestada
                          ? AppColors.tertiary
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
                if ((r.motivoGlosa ?? '').isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '"${r.motivoGlosa}"',
                    style: AppTypography.body.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar pagamento',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEditar,
          ),
          IconButton(
            tooltip: 'Excluir pagamento',
            icon: const Icon(Icons.delete_outline, size: 20),
            color: AppColors.error,
            onPressed: onExcluir,
          ),
        ],
      ),
    );
  }
}
