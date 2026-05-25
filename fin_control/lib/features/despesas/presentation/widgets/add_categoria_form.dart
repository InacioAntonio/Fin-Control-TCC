import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/create_categoria_usecase.dart';
import 'package:fin_control/shared/mixins/authenticated_user_mixin.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';

class AddCategoriaForm extends StatefulWidget {
  const AddCategoriaForm({super.key});

  @override
  State<AddCategoriaForm> createState() => _AddCategoriaFormState();
}

class _AddCategoriaFormState extends State<AddCategoriaForm>
    with AuthenticatedUserMixin {
  final _nomeCtrl = TextEditingController();
  final _createCategoria = getIt<CreateCategoriaUseCase>();

  bool _isSaving = false;

  @override
  void dispose() {
    _nomeCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nomeCtrl.text.isEmpty) return;
    setState(() => _isSaving = true);

    try {
      final userId = await getUserId();
      await _createCategoria(
        CategoriaDespesa(id: '', usuarioId: userId, nome: _nomeCtrl.text),
      );
      if (mounted) Navigator.pop(context, true);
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
          'Nova Categoria',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 24),
        ClinicalTextField(
          controller: _nomeCtrl,
          hintText: 'Ex: Alimentação',
          icon: Icons.label_outline,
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
                  'Salvar',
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
