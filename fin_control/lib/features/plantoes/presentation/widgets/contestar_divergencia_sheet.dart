import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';
import 'package:intl/intl.dart';

class ContestarDivergenciaSheet extends ConsumerStatefulWidget {
  final Servico servico;
  const ContestarDivergenciaSheet({super.key, required this.servico});

  @override
  ConsumerState<ContestarDivergenciaSheet> createState() =>
      _ContestarDivergenciaSheetState();
}

class _ContestarDivergenciaSheetState
    extends ConsumerState<ContestarDivergenciaSheet> {
  late final _textCtrl = TextEditingController(
    text: widget.servico.motivoContestacao ?? '',
  );
  final _dateFmt = DateFormat("dd 'de' MMM, yyyy", 'pt_BR');

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _enviar() {
    final motivo = _textCtrl.text.trim();
    if (motivo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, descreva o motivo da contestação.'),
        ),
      );
      return;
    }
    unawaited(
      ref
          .read(contestarDivergenciaProvider.notifier)
          .contestar(servico: widget.servico, motivo: motivo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.servico;
    final isSaving = ref.watch(contestarDivergenciaProvider).isLoading;
    ref.listen(contestarDivergenciaProvider, (prev, next) {
      final messenger = ScaffoldMessenger.of(context);
      if (next is AsyncError) {
        messenger.showSnackBar(
          SnackBar(content: Text(mensagemAmigavel(next.error))),
        );
      } else if (prev is AsyncLoading && next is AsyncData) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(
            backgroundColor: AppColors.secondaryContainer,
            content: Text(
              'Contestação registrada para ${s.tipo.nome}',
              style: const TextStyle(
                color: AppColors.onSecondaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
    });
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Contestar Divergência',
            style: AppTypography.headlineSm.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${s.tipo.nome} — ${_dateFmt.format(s.data)}',
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Motivo da contestação',
              hintText:
                  'Ex: Plantão de 12h noturno em 14/05 não foi computado integralmente...',
              helperText:
                  'Descreva a discrepância para auditoria com o setor financeiro do hospital',
            ),
          ),
          const SizedBox(height: 20),
          FormSaveButton(
            isSaving: isSaving,
            onPressed: _enviar,
            label: 'Enviar Contestação',
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
