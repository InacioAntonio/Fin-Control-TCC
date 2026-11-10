import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';

final _categoriaSchema = z.object({
  'nome': z.string().trim().min(1, 'Informe o nome da categoria.'),
});

class AddCategoriaSheet extends ConsumerStatefulWidget {
  const AddCategoriaSheet({super.key});

  @override
  ConsumerState<AddCategoriaSheet> createState() => _AddCategoriaSheetState();
}

class _AddCategoriaSheetState extends ConsumerState<AddCategoriaSheet> {
  final _nomeCtrl = TextEditingController();
  Map<String, String> _errors = {};

  @override
  void dispose() {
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

  Future<void> _save() async {
    final validation = _categoriaSchema.safeParse({'nome': _nomeCtrl.text});

    if (!validation.isValid) {
      setState(() {
        _errors = validation.errors;
      });
      final firstMsg = validation.errors.values.first;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(firstMsg)));
      return;
    }

    final nome = validation.data['nome'] as String;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(categoriasDespesaProvider.notifier).criarCategoria(nome);
      if (mounted) navigator.pop(true);
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível salvar a categoria. Tente novamente.',
            ),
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
          errorText: _errors['nome'],
          onChanged: (_) => _clearError('nome'),
        ),
        const SizedBox(height: 24),
        FormSaveButton(isSaving: isSaving, onPressed: _save),
        const SizedBox(height: 24),
      ],
    );
  }
}
