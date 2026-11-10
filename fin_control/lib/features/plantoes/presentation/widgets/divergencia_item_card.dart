import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/shadows.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/shared/widgets/atoms/primary_gradient_button.dart';
import 'package:intl/intl.dart';

class DivergenciaItemCard extends StatelessWidget {
  final Servico servico;
  final VoidCallback onContestar;
  final VoidCallback onDetalhes;

  const DivergenciaItemCard({
    super.key,
    required this.servico,
    required this.onContestar,
    required this.onDetalhes,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dateFmt = DateFormat("dd 'de' MMM, yyyy", 'pt_BR');
    final tipoStr = servico.tipoPlantao != null
        ? '${servico.quantidade.toStringAsFixed(0)}h ${servico.tipoPlantao!.label}'
        : '${servico.quantidade.toStringAsFixed(0)}h';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.ambient,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(servico),
            const SizedBox(height: 6),
            Text(
              '${dateFmt.format(servico.data)} • $tipoStr',
              style: AppTypography.body.copyWith(
                color: AppColors.onSurface.withValues(alpha: 0.6),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            _buildValoresCard(fmt, servico),
            if (servico.foiContestado) ...[
              const SizedBox(height: 12),
              _buildContestacao(servico, dateFmt),
            ],
            const SizedBox(height: 16),
            _buildActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Servico s) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.tipo.nome,
                style: AppTypography.titleLg.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (s.tipo.local != null) ...[
                const SizedBox(height: 2),
                Text(
                  s.tipo.local!,
                  style: AppTypography.body.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.divergenteBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            'DIVERGENTE',
            style: AppTypography.label.copyWith(
              color: AppColors.divergenteText,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildValoresCard(NumberFormat fmt, Servico s) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        children: [
          _linha(fmt, 'Valor Esperado', s.valorLiquidoPrevisto),
          const SizedBox(height: 8),
          _linha(fmt, 'Valor Recebido', s.valorRecebidoReal),
          if (s.glosa > 0) ...[
            const SizedBox(height: 8),
            _linha(fmt, 'Glosa', s.glosa),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.divergenteText,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Diferença',
                    style: AppTypography.title.copyWith(
                      color: AppColors.divergenteText,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              Text(
                fmt.format(s.diferenca.abs()),
                style: AppTypography.titleLg.copyWith(
                  color: AppColors.divergenteText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContestacao(Servico s, DateFormat dateFmt) {
    final quando = s.contestadoEm != null
        ? ' em ${dateFmt.format(s.contestadoEm!.toLocal())}'
        : '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.gavel_rounded,
                size: 16,
                color: AppColors.onSecondaryContainer,
              ),
              const SizedBox(width: 6),
              Text(
                'Contestação enviada$quando',
                style: AppTypography.label.copyWith(
                  color: AppColors.onSecondaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.motivoContestacao!,
            style: AppTypography.body.copyWith(
              color: AppColors.onSecondaryContainer,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: PrimaryGradientButton(
            label: servico.foiContestado ? 'Editar contestação' : 'Contestar',
            onPressed: onContestar,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton(
            onPressed: onDetalhes,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.outlineVariant),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Detalhes',
              style: AppTypography.title.copyWith(
                color: AppColors.primary,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _linha(NumberFormat fmt, String label, double valor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.body.copyWith(
            color: AppColors.onSurface.withValues(alpha: 0.6),
          ),
        ),
        Text(
          fmt.format(valor),
          style: AppTypography.title.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}
