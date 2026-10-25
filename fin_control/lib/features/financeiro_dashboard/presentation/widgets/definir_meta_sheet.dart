import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

final _metaSchema = z.object({
  'nome': z.string().trim().min(1, 'Informe um nome para a meta'),
  'valor': z.number().positive('Informe um valor de meta válido e maior que zero'),
});

class DefinirMetaSheet extends StatefulWidget {
  final double? valorMetaAtual;
  final int? percentualAlertaAtual;
  final String? nomeAtual;
  final Future<void> Function(double valorMeta, int percentualAlerta, String nome) onSalvar;

  const DefinirMetaSheet({
    super.key,
    this.valorMetaAtual,
    this.percentualAlertaAtual,
    this.nomeAtual,
    required this.onSalvar,
  });

  @override
  State<DefinirMetaSheet> createState() => _DefinirMetaSheetState();
}

class _DefinirMetaSheetState extends State<DefinirMetaSheet> {
  late final TextEditingController _valorCtrl;
  late final TextEditingController _nomeCtrl;
  late double _percentualAlerta;
  bool _isSaving = false;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _valorCtrl = TextEditingController(
      text: widget.valorMetaAtual?.toStringAsFixed(2) ?? '',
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

  Future<void> _salvar() async {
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(firstMsg)),
      );
      return;
    }

    final data = validation.data;
    final nome = data['nome'] as String;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await widget.onSalvar(valor, _percentualAlerta.round(), nome);
      if (mounted) navigator.pop();
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
        messenger.showSnackBar(
          const SnackBar(content: Text('Não foi possível salvar a meta. Tente novamente.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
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
          isSaving: _isSaving,
          onPressed: _salvar,
          label: 'Salvar Meta',
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

