import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Resumo da revisão (RF-03): quantos plantões entram e quanto somam, que
/// serviços serão criados e quantas linhas ficam de fora.
class ImportacaoResumoCard extends StatelessWidget {
  final int quantidade;
  final double somaPrevista;
  final List<String> servicosNovos;
  final int duplicadasDeFora;
  final int comErro;
  final List<ColunaReconhecida> colunasRenomeadas;

  const ImportacaoResumoCard({
    super.key,
    required this.quantidade,
    required this.somaPrevista,
    required this.servicosNovos,
    required this.duplicadasDeFora,
    required this.comErro,
    this.colunasRenomeadas = const [],
  });

  static final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

  @override
  Widget build(BuildContext context) {
    final deFora = duplicadasDeFora + comErro;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            quantidade == 1 ? '1 plantão' : '$quantidade plantões',
            style: AppTypography.headline.copyWith(color: AppColors.onSurface),
          ),
          Text(
            quantidade == 1 ? 'pronto para importar' : 'prontos para importar',
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Previsto dos plantões importados',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _moeda.format(somaPrevista),
                style: AppTypography.title.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (servicosNovos.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Topico(
              icone: Icons.add_business_outlined,
              cor: AppColors.primary,
              titulo: servicosNovos.length == 1
                  ? '1 serviço novo será criado'
                  : '${servicosNovos.length} serviços novos serão criados',
              detalhe: servicosNovos.join(', '),
            ),
          ],
          if (deFora > 0) ...[
            const SizedBox(height: 16),
            _Topico(
              icone: Icons.remove_circle_outline,
              cor: comErro > 0 ? AppColors.error : AppColors.onSurfaceVariant,
              titulo: deFora == 1
                  ? '1 linha fica de fora'
                  : '$deFora linhas ficam de fora',
              detalhe: [
                if (duplicadasDeFora > 0)
                  duplicadasDeFora == 1
                      ? '1 já cadastrada'
                      : '$duplicadasDeFora já cadastradas',
                if (comErro > 0)
                  comErro == 1 ? '1 com erro' : '$comErro com erro',
              ].join(' e '),
            ),
          ],
          if (colunasRenomeadas.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Topico(
              icone: Icons.view_column_outlined,
              cor: AppColors.onSurfaceVariant,
              titulo: 'Colunas reconhecidas',
              detalhe: colunasRenomeadas
                  .map((c) => '${c.titulo} → ${c.campo.rotulo}')
                  .join('\n'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Topico extends StatelessWidget {
  final IconData icone;
  final Color cor;
  final String titulo;
  final String detalhe;

  const _Topico({
    required this.icone,
    required this.cor,
    required this.titulo,
    required this.detalhe,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 20, color: cor),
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
    );
  }
}
