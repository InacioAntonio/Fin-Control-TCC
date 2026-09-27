import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/create_categoria_usecase.dart';
import 'package:fin_control/shared/mixins/authenticated_user_mixin.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

class AddCategoriaForm extends StatefulWidget {
  const AddCategoriaForm({super.key});
  @override
  State<AddCategoriaForm> createState() => _AddCategoriaFormState();
}

class _AddCategoriaFormState extends State<AddCategoriaForm> with AuthenticatedUserMixin {
  final _nomeCtrl = TextEditingController();
  final _createCategoria = getIt<CreateCategoriaUseCase>();
  bool _isSaving = false;

  @override
  void dispose() { _nomeCtrl.dispose(); super.dispose(); }

  Future<void> _save() async {
    final nome = _nomeCtrl.text.trim();
    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o nome da categoria.')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final userId = await getUserId();
      await _createCategoria(CategoriaDespesa(id: '', usuarioId: userId, nome: nome));
      if (mounted) navigator.pop(true);
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Não foi possível salvar a categoria. Tente novamente.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ClinicalTextField(controller: _nomeCtrl, hintText: 'Ex: Alimentação', icon: Icons.label_outline),
      const SizedBox(height: 24),
      FormSaveButton(isSaving: _isSaving, onPressed: _save),
      const SizedBox(height: 24),
    ],
  );
}
