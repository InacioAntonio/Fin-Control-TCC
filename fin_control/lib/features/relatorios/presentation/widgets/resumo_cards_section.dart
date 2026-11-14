import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/molecules/resumo_mes_cards.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_despesas_entity.dart';
import 'package:fin_control/features/relatorios/domain/entities/relatorio_plantoes_entity.dart';

class ResumoCardsSection extends StatelessWidget {
  final RelatorioDespesasEntity relatorioDespesas;
  final RelatorioPlantoesEntity relatorioPlantoes;

  /// Saldo já calculado no domínio (ADR-0005; docs/RULES.md R3).
  final double saldo;

  /// Mês selecionado (os cards dizem o período, docs/RULES.md R1).
  final DateTime mes;

  const ResumoCardsSection({
    super.key,
    required this.relatorioDespesas,
    required this.relatorioPlantoes,
    required this.saldo,
    required this.mes,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    );
    final nomeMes = DateFormat('MMMM', 'pt_BR').format(mes);
    final qtdPlantoes = relatorioPlantoes.quantidade;
    final qtdDespesas = relatorioDespesas.quantidade;

    return Column(
      children: [
        _buildSaldoCard(currencyFormat, saldo, nomeMes),
        const SizedBox(height: 12),
        ResumoMesCardsPar(
          esquerda: ResumoMesCard(
            titulo: 'Previsto em $nomeMes',
            valor: currencyFormat.format(relatorioPlantoes.total),
            subtitulo:
                '${qtdPlantoes == 1 ? '1 plantão' : '$qtdPlantoes plantões'}'
                ' · ${currencyFormat.format(relatorioPlantoes.totalRecebido)} recebidos',
            icone: Icons.work_outline,
            cor: AppColors.primary,
          ),
          direita: ResumoMesCard(
            titulo: 'Despesas em $nomeMes',
            valor: currencyFormat.format(relatorioDespesas.total),
            subtitulo: qtdDespesas == 1 ? '1 despesa' : '$qtdDespesas despesas',
            icone: Icons.receipt_long_outlined,
            cor: AppColors.error,
          ),
        ),
      ],
    );
  }

  Widget _buildSaldoCard(NumberFormat format, double saldo, String nomeMes) {
    final isPositive = saldo >= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPositive
              ? [AppColors.gradStart, AppColors.gradEnd]
              : [AppColors.error, AppColors.error.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo de $nomeMes',
            style: AppTypography.label.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            format.format(saldo),
            style: AppTypography.headline.copyWith(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
