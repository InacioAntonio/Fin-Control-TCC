import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/totais_plantoes.dart';
import 'package:intl/intl.dart';

/// Card de total do Histórico. O rótulo acompanha o chip de status
/// selecionado (docs/RULES.md, R1 e R7).
class PlantoesTotalizadorCard extends StatelessWidget {
  final TotaisPlantoes totais;
  final StatusServico? filtroStatus;
  final bool buscaAtiva;
  final NumberFormat currencyFmt;

  const PlantoesTotalizadorCard({
    super.key,
    required this.totais,
    required this.filtroStatus,
    required this.currencyFmt,
    this.buscaAtiva = false,
  });

  @override
  Widget build(BuildContext context) {
    final (rotulo, valor, subtitulo) = _conteudo();

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.gradStart, AppColors.gradEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: AppTypography.label.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.8),
              letterSpacing: 0.5,
            ),
          ),
          if (valor != null) ...[
            const SizedBox(height: 6),
            Text(
              currencyFmt.format(valor),
              style: AppTypography.headlineSm.copyWith(
                color: AppColors.onPrimary,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            buscaAtiva ? '$subtitulo · busca aplicada' : subtitulo,
            style: AppTypography.label.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  (String, double?, String) _conteudo() {
    switch (filtroStatus) {
      case StatusServico.pago || StatusServico.pagoParcial:
        return (
          'Recebido · todos os meses',
          totais.recebido,
          _plural(totais.quantidadeRecebidos, 'recebido', 'recebidos'),
        );
      case StatusServico.cancelado:
        return (
          'Cancelados · todos os meses',
          null,
          'Plantões cancelados não entram nos totais',
        );
      case null ||
          StatusServico.pendente ||
          StatusServico.atrasado ||
          StatusServico.divergente:
        return (
          'A receber · todos os meses',
          totais.aReceber,
          _plural(totais.quantidadeAReceber, 'a receber', 'a receber'),
        );
    }
  }

  static String _plural(int n, String singular, String plural) =>
      n == 1 ? '1 plantão $singular' : '$n plantões $plural';
}
