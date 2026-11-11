import 'package:flutter/material.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_empty_state.dart';

/// Região vazia da lista do Histórico. Substitui só a lista: busca, chips e
/// card de total continuam visíveis (LEI 4).
class PendentesEmptySection extends StatelessWidget {
  /// `true` quando há plantões, mas nenhum passa pela busca ou pelo chip.
  final bool porFiltro;

  const PendentesEmptySection({super.key, this.porFiltro = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: ClinicalEmptyState(
        icon: porFiltro ? Icons.filter_alt_off_outlined : Icons.event_note,
        message: porFiltro
            ? 'Nenhum plantão com os filtros atuais.'
            : 'Nenhum plantão encontrado.\nSeus plantões aparecerão aqui.',
      ),
    );
  }
}
