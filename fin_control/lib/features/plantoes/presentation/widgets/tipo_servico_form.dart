import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

final _tipoServicoSchema = z.object({
  'nome': z.string().trim().min(
    1,
    'Informe o nome do vínculo ou especialidade',
  ),
  'valor': z.number().positive(
    'Informe um valor por hora válido maior que zero',
  ),
});

/// Formulário puro: valida localmente e delega o envio via [onSubmit].
class TipoServicoForm extends StatefulWidget {
  final TipoServico? tipoServico;
  final bool isSaving;
  final void Function(
    String nome,
    String? local,
    double valorServico,
    double valorDesconto,
  )
  onSubmit;

  const TipoServicoForm({
    super.key,
    this.tipoServico,
    required this.onSubmit,
    this.isSaving = false,
  });

  bool get isEditing => tipoServico != null;

  @override
  State<TipoServicoForm> createState() => _TipoServicoFormState();
}

class _TipoServicoFormState extends State<TipoServicoForm> {
  late final TextEditingController _nomeCtrl;
  late final TextEditingController _localCtrl;
  late final TextEditingController _valorCtrl;
  late final TextEditingController _descontoCtrl;

  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    final tipo = widget.tipoServico;
    _nomeCtrl = TextEditingController(text: tipo?.nome ?? '');
    _localCtrl = TextEditingController(text: tipo?.local ?? '');
    _valorCtrl = TextEditingController(
      text: tipo != null ? formatarMoedaCampo(tipo.valorServico) : '',
    );
    _descontoCtrl = TextEditingController(
      text: tipo != null && tipo.valorDesconto > 0
          ? formatarMoedaCampo(tipo.valorDesconto)
          : '',
    );
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _localCtrl.dispose();
    _valorCtrl.dispose();
    _descontoCtrl.dispose();
    super.dispose();
  }

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() {
        _errors = Map.from(_errors)..remove(field);
      });
    }
  }

  void _save() {
    if (widget.isSaving) return;
    final nome = _nomeCtrl.text.trim();
    final localText = _localCtrl.text.trim();
    final local = localText.isEmpty ? null : localText;
    final valorServico = parseMoeda(_valorCtrl.text);
    final valorDesconto = _descontoCtrl.text.trim().isEmpty
        ? 0.0
        : parseMoeda(_descontoCtrl.text);

    final validation = _tipoServicoSchema.safeParse({
      'nome': _nomeCtrl.text,
      'valor': valorServico,
    });

    if (!validation.isValid) {
      setState(() {
        _errors = validation.errors;
      });
      final firstMsg = validation.errors.values.first;
      if (mounted) {
        ScaffoldMessenger.of(context).mostrarErro(firstMsg);
      }
      return;
    }

    widget.onSubmit(nome, local, valorServico, valorDesconto);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClinicalTextField(
          controller: _nomeCtrl,
          labelText: 'Vínculo / Especialidade',
          hintText: 'Ex: Plantão UTI Adulto, PS Infantil',
          helperText: 'Identificação do plantão ou especialidade médica',
          icon: Icons.local_hospital_outlined,
          errorText: _errors['nome'],
          onChanged: (_) => _clearError('nome'),
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _localCtrl,
          labelText: 'Hospital / Local de Atendimento',
          hintText: 'Ex: Hospital Santa Casa, UPA Central',
          helperText: 'Instituição ou local onde o plantão é realizado',
          icon: Icons.business_outlined,
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorCtrl,
          labelText: 'Valor Base por Hora',
          hintText: 'Ex: 120.00',
          helperText: 'Valor acordado por hora de trabalho (R\$)',
          icon: Icons.attach_money,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _errors['valor'],
          onChanged: (_) => _clearError('valor'),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _descontoCtrl,
          labelText: 'Retenção / Imposto Padrão (%)',
          hintText: 'Ex: 11.5 (opcional)',
          helperText: 'Percentual estimado retido em folha/RPA',
          icon: Icons.percent,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 24),
        FormSaveButton(
          isSaving: widget.isSaving,
          onPressed: _save,
          label: widget.isEditing ? 'Salvar Alterações' : 'Cadastrar Serviço',
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
