import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

class AddCategoriaForm extends ConsumerStatefulWidget {
  const AddCategoriaForm({super.key});

  @override
  ConsumerState<AddCategoriaForm> createState() => _AddCategoriaFormState();
}

class _AddCategoriaFormState extends ConsumerState<AddCategoriaForm> {
  final _nomeCtrl = TextEditingController();

  @override
  void dispose() {
    _nomeCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final nome = _nomeCtrl.text.trim();
    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o nome da categoria.')),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(categoriasDespesaProvider.notifier).criarCategoria(nome);
      if (mounted) navigator.pop(true);
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar a categoria. Tente novamente.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(categoriasDespesaProvider).isLoading;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClinicalTextField(
          controller: _nomeCtrl,
          hintText: 'Ex: Alimentação',
          icon: Icons.label_outline,
        ),
        const SizedBox(height: 24),
        FormSaveButton(isSaving: isSaving, onPressed: _save),
        const SizedBox(height: 24),
      ],
    );
  }
}
