import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';

class GraficosSection extends StatelessWidget {
  final List<CategoriaValor> despesasPorCategoria;
  final List<CategoriaValor> receitasPorHospital;
  final int mes;
  final int ano;
  final VoidCallback onMesAnterior;
  final VoidCallback? onProximoMes;

  const GraficosSection({
    super.key,
    required this.despesasPorCategoria,
    required this.receitasPorHospital,
    required this.mes,
    required this.ano,
    required this.onMesAnterior,
    this.onProximoMes,
  });

  @override
  Widget build(BuildContext context) {
    final nomeMes = DateFormat('MMMM yyyy', 'pt_BR').format(DateTime(ano, mes));

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          _PeriodSelector(
            nomeMes: nomeMes,
            onMesAnterior: onMesAnterior,
            onProximoMes: onProximoMes,
          ),
          const SizedBox(height: 12),
          const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.onSurfaceVariant,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Despesas'),
              Tab(text: 'Receitas'),
            ],
          ),
          SizedBox(
            height: 330,
            child: TabBarView(
              children: [
                _PieView(
                  itens: despesasPorCategoria,
                  emptyMessage: 'Nenhuma despesa registrada no período',
                ),
                _PieView(
                  itens: receitasPorHospital,
                  emptyMessage: 'Nenhuma receita registrada no período',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final String nomeMes;
  final VoidCallback onMesAnterior;
  final VoidCallback? onProximoMes;

  const _PeriodSelector({
    required this.nomeMes,
    required this.onMesAnterior,
    this.onProximoMes,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: onMesAnterior,
          visualDensity: VisualDensity.compact,
          color: AppColors.primary,
        ),
        SizedBox(
          width: 140,
          child: Text(
            nomeMes.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppTypography.label.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: onProximoMes,
          visualDensity: VisualDensity.compact,
          color: onProximoMes != null
              ? AppColors.primary
              : AppColors.onSurfaceVariant.withValues(alpha: 0.3),
        ),
      ],
    );
  }
}

class _PieView extends StatelessWidget {
  final List<CategoriaValor> itens;
  final String emptyMessage;

  const _PieView({required this.itens, required this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    if (itens.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyMessage,
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final total = itens.fold<double>(0, (s, e) => s + e.valor);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: itens.map((e) {
                  final pct = total > 0 ? (e.valor / total * 100) : 0.0;
                  return PieChartSectionData(
                    value: e.valor,
                    color: Color(e.corHex),
                    title: '${pct.toStringAsFixed(0)}%',
                    titleStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    radius: 50,
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 70,
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                children: itens
                    .map((e) => _LegendItem(item: e, fmt: fmt))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final CategoriaValor item;
  final NumberFormat fmt;

  const _LegendItem({required this.item, required this.fmt});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: Color(item.corHex),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '${item.nome} · ${fmt.format(item.valor)}',
          style: AppTypography.label.copyWith(
            fontSize: 11,
            color: AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}
