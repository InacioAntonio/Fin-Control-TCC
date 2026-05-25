import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';
import 'package:fin_control/shared/mixins/authenticated_user_mixin.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';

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

  Future<void> _save() async {
    if (_nomeCtrl.text.isEmpty || _valorCtrl.text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Por favor, preencha o Nome e o Valor Padrão.'),
          ),
        );
      }
      return;
    }

    final valorServico = double.tryParse(_valorCtrl.text.replaceAll(',', '.'));
    if (valorServico == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Valor inválido')),
        );
      }
      return;
    }
    final valorDesconto = _descontoCtrl.text.isEmpty
        ? 0.0
        : (double.tryParse(_descontoCtrl.text.replaceAll(',', '.')) ?? 0.0);

    setState(() => _isSaving = true);

    try {
      final tipo = widget.tipoServico;
      if (widget.isEditing && tipo != null) {
        await _updateTipoServico(
          TipoServico(
            id: tipo.id,
            usuarioId: tipo.usuarioId,
            nome: _nomeCtrl.text,
            local: _localCtrl.text.isEmpty ? null : _localCtrl.text,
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
            nome: _nomeCtrl.text,
            local: _localCtrl.text.isEmpty ? null : _localCtrl.text,
            valorServico: valorServico,
            valorDesconto: valorDesconto,
          ),
        );
      }
      widget.onSave();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.isEditing ? 'Editar Serviço' : 'Novo Serviço',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 24),
        ClinicalTextField(
          controller: _nomeCtrl,
          hintText: 'Ex: Consultoria de UX',
          icon: Icons.work_outline,
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _localCtrl,
          hintText: 'Nome do Cliente ou "Remoto"',
          icon: Icons.business_center_outlined,
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorCtrl,
          hintText: 'Valor Padrão da Hora/Projeto (Ex: 150.00)',
          icon: Icons.attach_money,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _descontoCtrl,
          hintText: 'Desconto/Imposto Padrão % (Opcional)',
          icon: Icons.percent,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: AppColors.onPrimary,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  'Salvar Serviço',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
