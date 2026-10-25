import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';
import 'package:fin_control/shared/mixins/authenticated_user_mixin.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

final _tipoServicoSchema = z.object({
  'nome': z.string().trim().min(1, 'Informe o nome do vínculo ou especialidade'),
  'valor': z.number().positive('Informe um valor por hora válido maior que zero'),
});

class TipoServicoForm extends StatefulWidget {
  final TipoServico? tipoServico;
  final VoidCallback onSave;

  const TipoServicoForm({super.key, this.tipoServico, required this.onSave});

  bool get isEditing => tipoServico != null;

  @override
  State<TipoServicoForm> createState() => _TipoServicoFormState();
}

class _TipoServicoFormState extends State<TipoServicoForm>
    with AuthenticatedUserMixin {
  late final TextEditingController _nomeCtrl;
  late final TextEditingController _localCtrl;
  late final TextEditingController _valorCtrl;
  late final TextEditingController _descontoCtrl;

  final _createTipoServico = getIt<CreateTipoServicoUseCase>();
  final _updateTipoServico = getIt<UpdateTipoServicoUseCase>();

  bool _isSaving = false;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    final tipo = widget.tipoServico;
    _nomeCtrl = TextEditingController(text: tipo?.nome ?? '');
    _localCtrl = TextEditingController(text: tipo?.local ?? '');
    _valorCtrl = TextEditingController(
      text: tipo != null ? tipo.valorServico.toStringAsFixed(2) : '',
    );
    _descontoCtrl = TextEditingController(
      text: tipo != null && tipo.valorDesconto > 0
          ? tipo.valorDesconto.toStringAsFixed(2)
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

  Future<void> _save() async {
    final nome = _nomeCtrl.text.trim();
    final localText = _localCtrl.text.trim();
    final local = localText.isEmpty ? null : localText;
    final valorServico = parseMoeda(_valorCtrl.text);
    final valorDesconto = _descontoCtrl.text.trim().isEmpty ? 0.0 : parseMoeda(_descontoCtrl.text);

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(firstMsg)),
        );
      }
      return;
    }

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final tipo = widget.tipoServico;
      if (widget.isEditing && tipo != null) {
        await _updateTipoServico(
          TipoServico(
            id: tipo.id,
            usuarioId: tipo.usuarioId,
            nome: nome,
            local: local,
            valorServico: valorServico,
            valorDesconto: valorDesconto,
          ),
        );
      } else {
        final userId = await getUserId();
        await _createTipoServico(
          TipoServico(
            id: '',
            usuarioId: userId,
            nome: nome,
            local: local,
            valorServico: valorServico,
            valorDesconto: valorDesconto,
          ),
        );
      }
      widget.onSave();
      if (mounted) {
        navigator.pop();
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar o serviço. Tente novamente.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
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
          isSaving: _isSaving,
          onPressed: _save,
          label: widget.isEditing ? 'Salvar Alterações' : 'Cadastrar Serviço',
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
