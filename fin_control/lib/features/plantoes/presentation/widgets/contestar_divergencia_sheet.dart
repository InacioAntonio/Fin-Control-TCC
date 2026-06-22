import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:intl/intl.dart';

class ContestarDivergenciaSheet extends StatefulWidget {
  final Servico servico;
  const ContestarDivergenciaSheet({super.key, required this.servico});

  @override
  State<ContestarDivergenciaSheet> createState() => _ContestarDivergenciaSheetState();
}

class _ContestarDivergenciaSheetState extends State<ContestarDivergenciaSheet> {
  final _textCtrl = TextEditingController();
  final _dateFmt = DateFormat("dd 'de' MMM, yyyy", 'pt_BR');

  @override
  void dispose() { _textCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final s = widget.servico;
    return Container(
      decoration: const BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 24, left: 24, right: 24, top: 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        Text('Contestar Divergência', style: AppTypography.headlineSm.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('${s.tipo.nome} — ${_dateFmt.format(s.data)}',
            style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 16),
        TextField(controller: _textCtrl, maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Motivo da contestação',
            hintText: 'Ex: Plantão de 12h noturno no dia 14/05 não foi computado...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary, width: 2)))),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: () { Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: AppColors.secondaryContainer,
              content: Text('Contestação registrada para ${s.tipo.nome}',
                  style: const TextStyle(color: AppColors.onSecondaryContainer, fontWeight: FontWeight.w600)))); },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: Text('Enviar Contestação', style: AppTypography.title.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.bold)))),
        const SizedBox(height: 16),
      ]),
    );
  }
}
