import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_card.dart';
import 'package:fin_control/shared/widgets/atoms/primary_gradient_button.dart';
import 'package:fin_control/shared/widgets/atoms/status_badge.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

class DivergenciasPage extends StatefulWidget {
  const DivergenciasPage({super.key});

  @override
  State<DivergenciasPage> createState() => _DivergenciasPageState();
}

class _DivergenciasPageState extends State<DivergenciasPage> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: AppColors.primary),
          onPressed: () {},
        ),
        title: Text(
          'Controle de\nDivergências',
          textAlign: TextAlign.center,
          style: AppTypography.titleLg.copyWith(color: AppColors.primary, height: 1.2),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: AppColors.primary),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSearchBar(),
            const SizedBox(height: 24),
            _buildTotalDivergenteCard(),
            const SizedBox(height: 24),
            _buildTabs(),
            const SizedBox(height: 24),
            _buildDivergenciasList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8), // sm rounded corners as per specs
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Buscar por hospital, data...',
          hintStyle: AppTypography.body.copyWith(color: AppColors.onSurface.withValues(alpha: 0.5)),
          prefixIcon: Icon(Icons.search, color: AppColors.onSurface.withValues(alpha: 0.5)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildTotalDivergenteCard() {
    return ClinicalCard(
      child: Row(
        children: [
          Container(
            width: 4,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.divergenteText,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL DIVERGENTE',
                  style: AppTypography.label.copyWith(
                    letterSpacing: 1.2,
                    color: AppColors.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'R\$ 3.450,00',
                  style: AppTypography.display.copyWith(color: AppColors.divergenteText),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.divergenteBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.divergenteText),
                      const SizedBox(width: 4),
                      Text(
                        '12 Plantões Afetados',
                        style: AppTypography.label.copyWith(color: AppColors.divergenteText, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedTabIndex = 0),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _selectedTabIndex == 0 ? AppColors.surfaceContainerLowest : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                boxShadow: _selectedTabIndex == 0 
                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))]
                    : [],
              ),
              alignment: Alignment.center,
              child: Text(
                'Pendentes',
                style: AppTypography.title.copyWith(
                  color: _selectedTabIndex == 0 ? AppColors.primary : AppColors.onSurface.withValues(alpha: 0.5),
                  fontWeight: _selectedTabIndex == 0 ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedTabIndex = 1),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _selectedTabIndex == 1 ? AppColors.surfaceContainerLowest : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                'Resolvidos',
                style: AppTypography.title.copyWith(
                  color: _selectedTabIndex == 1 ? AppColors.primary : AppColors.onSurface.withValues(alpha: 0.5),
                  fontWeight: _selectedTabIndex == 1 ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDivergenciasList() {
    // Dummy data baseada no mockup
    return Column(
      children: [
        _buildDivergenciaItem(
          hospital: 'Hospital Israelita Albert Einstein',
          data: '14 Out, 2023',
          horario: '12h Diurno',
          valorEsperado: 2000.0,
          valorRecebido: 1500.0,
          diferenca: 500.0,
        ),
        const SizedBox(height: 16),
        _buildDivergenciaItem(
          hospital: 'Sírio-Libanês',
          data: '10 Out, 2023',
          horario: '6h Noturno',
          valorEsperado: 1200.0,
          valorRecebido: 900.0,
          diferenca: 300.0,
        ),
      ],
    );
  }

  Widget _buildDivergenciaItem({
    required String hospital,
    required String data,
    required String horario,
    required double valorEsperado,
    required double valorRecebido,
    required double diferenca,
  }) {
    return ClinicalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  hospital,
                  style: AppTypography.titleLg,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              const StatusBadge(status: StatusServico.divergente),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$data • $horario',
            style: AppTypography.body.copyWith(color: AppColors.onSurface.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Valor Esperado', style: AppTypography.body.copyWith(color: AppColors.onSurface.withValues(alpha: 0.6))),
                    Text('R\$ ${valorEsperado.toStringAsFixed(2).replaceAll('.', ',')}', style: AppTypography.title),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Valor Recebido', style: AppTypography.body.copyWith(color: AppColors.onSurface.withValues(alpha: 0.6))),
                    Text('R\$ ${valorRecebido.toStringAsFixed(2).replaceAll('.', ',')}', style: AppTypography.title),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(color: Colors.white, height: 1), // Using white divider in the soft background
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: AppColors.divergenteText),
                        const SizedBox(width: 4),
                        Text('Diferença', style: AppTypography.title.copyWith(color: AppColors.divergenteText)),
                      ],
                    ),
                    Text(
                      'R\$ ${diferenca.toStringAsFixed(2).replaceAll('.', ',')}',
                      style: AppTypography.title.copyWith(color: AppColors.divergenteText, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: PrimaryGradientButton(
                  label: 'Contestar',
                  onPressed: () {},
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Detalhes',
                    style: AppTypography.title.copyWith(color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
