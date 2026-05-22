import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/dashboard_data.dart';

class GraficosSection extends StatelessWidget {
  final List<CategoriaValor> despesasPorCategoria;
  final List<CategoriaValor> receitasPorHospital;

  const GraficosSection({
    super.key,
    required this.despesasPorCategoria,
    required this.receitasPorHospital,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.onSurfaceVariant,
            indicatorColor: AppColors.primary,
            tabs: const [
              Tab(text: 'Despesas'),
              Tab(text: 'Receitas'),
            ],
          ),
          SizedBox(
            height: 300,
            child: TabBarView(
              children: [
                _PieView(itens: despesasPorCategoria, label: 'despesas'),
                _PieView(itens: receitasPorHospital, label: 'receitas'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PieView extends StatelessWidget {
  final List<CategoriaValor> itens;
  final String label;

  const _PieView({required this.itens, required this.label});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    if (itens.isEmpty) {
      return Center(
        child: Text(
          'Sem $label no período',
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
      );
    }

    final total = itens.fold<double>(0, (s, e) => s + e.valor);

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 36,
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
                  radius: 60,
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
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
