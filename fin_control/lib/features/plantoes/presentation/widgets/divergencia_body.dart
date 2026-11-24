import 'package:flutter/material.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_search_bar.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_total_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_segment_control.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_item_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_error_view.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_empty_view.dart';

class DivergenciaBody extends StatelessWidget {
  final bool isLoading;
  final String? erro;
  final List<Servico> filtradas;
  final TextEditingController searchCtrl;
  final DivergenciaSegmento segmento;
  final String totalFormatado;
  final ValueChanged<DivergenciaSegmento> onSegmentChanged;
  final VoidCallback onRetry;
  final void Function(Servico) onContestar;
  final void Function(Servico) onDetalhes;

  const DivergenciaBody({
    super.key,
    required this.isLoading,
    this.erro,
    required this.filtradas,
    required this.searchCtrl,
    required this.segmento,
    required this.totalFormatado,
    required this.onSegmentChanged,
    required this.onRetry,
    required this.onContestar,
    required this.onDetalhes,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (erro != null) return DivergenciaErrorView(onRetry: onRetry);

    return Column(
      children: [
        DivergenciaSearchBar(controller: searchCtrl),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                DivergenciaTotalCard(
                  totalFormatado: totalFormatado,
                  quantidadeAfetados: filtradas.length,
                ),
                const SizedBox(height: 24),
                DivergenciaSegmentControl(
                  selected: segmento,
                  onChanged: onSegmentChanged,
                ),
                const SizedBox(height: 20),
                filtradas.isEmpty
                    ? DivergenciaEmptyView(
                        query: searchCtrl.text,
                        segmento: segmento,
                      )
                    : Column(
                        children: filtradas
                            .map(
                              (s) => Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: DivergenciaItemCard(
                                  servico: s,
                                  onContestar: () => onContestar(s),
                                  onDetalhes: () => onDetalhes(s),
                                ),
                              ),
                            )
                            .toList(),
                      ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
