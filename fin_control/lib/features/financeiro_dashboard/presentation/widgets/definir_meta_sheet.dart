import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

final _metaSchema = z.object({
  'nome': z.string().trim().min(1, 'Informe um nome para a meta'),
  'valor': z.number().positive(
    'Informe um valor de meta válido e maior que zero',
  ),
});

class DefinirMetaSheet extends ConsumerStatefulWidget {
  /// Id da meta em edição; nulo ao criar uma meta nova.
  final String? metaId;
  final double? valorMetaAtual;
  final int? percentualAlertaAtual;
  final String? nomeAtual;

  const DefinirMetaSheet({
    super.key,
    this.metaId,
    this.valorMetaAtual,
    this.percentualAlertaAtual,
    this.nomeAtual,
  });

  @override
  ConsumerState<DefinirMetaSheet> createState() => _DefinirMetaSheetState();
}

class _DefinirMetaSheetState extends ConsumerState<DefinirMetaSheet> {
  late final TextEditingController _valorCtrl;
  late final TextEditingController _nomeCtrl;
  late double _percentualAlerta;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _valorCtrl = TextEditingController(
      text: widget.valorMetaAtual == null
          ? ''
          : formatarMoedaCampo(widget.valorMetaAtual!),
    );
    _nomeCtrl = TextEditingController(text: widget.nomeAtual ?? '');
    _percentualAlerta = (widget.percentualAlertaAtual ?? 80).toDouble();
  }

  @override
  void dispose() {
    _valorCtrl.dispose();
    _nomeCtrl.dispose();
    super.dispose();
  }

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() {
        _errors = Map.from(_errors)..remove(field);
      });
    }
  }

  void _salvar() {
    final valor = parseMoeda(_valorCtrl.text);

    final validation = _metaSchema.safeParse({
      'nome': _nomeCtrl.text,
      'valor': valor,
    });

    if (!validation.isValid) {
      setState(() {
        _errors = validation.errors;
      });
      final firstMsg = validation.errors.values.first;
      ScaffoldMessenger.of(context).mostrarErro(firstMsg);
      return;
    }

    final data = validation.data;
    final nome = data['nome'] as String;

    ref
        .read(metaSaveProvider.notifier)
        .salvar(
          id: widget.metaId,
          valorMeta: valor,
          percentualAlerta: _percentualAlerta.round(),
          nome: nome,
        );
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(metaSaveProvider).isLoading;
    ref.listen(metaSaveProvider, (prev, next) {
      if (next is AsyncError) {
        ScaffoldMessenger.of(context).mostrarErro(mensagemAmigavel(next.error));
      } else if (prev is AsyncLoading && next is AsyncData) {
        Navigator.of(context).pop();
      }
    });
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClinicalTextField(
          controller: _nomeCtrl,
          labelText: 'Objetivo / Meta Financeira',
          hintText: 'Ex: Reserva de Emergência, Especialização, Congresso',
          helperText: 'Identifique sua meta de economia médica ou pessoal',
          icon: Icons.flag_outlined,
          maxLength: 40,
          errorText: _errors['nome'],
          onChanged: (_) => _clearError('nome'),
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorCtrl,
          labelText: 'Valor Alvo da Meta (R\$)',
          hintText: 'Ex: 5000.00',
          helperText: 'Valor financeiro total a ser alcançado',
          icon: Icons.savings_outlined,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _errors['valor'],
          onChanged: (_) => _clearError('valor'),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Notificar alerta ao atingir ${_percentualAlerta.round()}% da meta',
          style: AppTypography.label.copyWith(color: AppColors.onSurface),
        ),
        Slider(
          value: _percentualAlerta,
          min: 70,
          max: 90,
          divisions: 4,
          activeColor: AppColors.primary,
          label: '${_percentualAlerta.round()}%',
          onChanged: (v) => setState(() => _percentualAlerta = v),
        ),
        const SizedBox(height: 16),
        FormSaveButton(
          isSaving: isSaving,
          onPressed: _salvar,
          label: 'Salvar Meta',
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
