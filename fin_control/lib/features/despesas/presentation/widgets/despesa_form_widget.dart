import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/despesas/presentation/widgets/categoria_dropdown.dart';
import 'package:fin_control/features/despesas/presentation/widgets/categoria_resolver_mixin.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';

class DespesaFormWidget extends ConsumerStatefulWidget {
  final Despesa? despesa;
  final VoidCallback onSave;
  final List<CategoriaDespesa>? categorias;
  final FutureOr<dynamic> Function()? onDelete;

  const DespesaFormWidget({
    super.key,
    this.despesa,
    required this.onSave,
    this.categorias,
    this.onDelete,
  });

  bool get isEditing => despesa != null;

  @override
  ConsumerState<DespesaFormWidget> createState() => _DespesaFormWidgetState();
}

class _DespesaFormWidgetState extends ConsumerState<DespesaFormWidget>
    with CategoriaResolverMixin {
  late final TextEditingController _descricaoCtrl;
  late final TextEditingController _valorCtrl;
  String? _categoriaIdSelecionada;
  Timer? _debounce;
  bool _inicializouCategoria = false;

  @override
  void initState() {
    super.initState();
    _descricaoCtrl = TextEditingController(
      text: widget.despesa?.descricao ?? '',
    );
    _valorCtrl = TextEditingController(
      text: widget.despesa != null
          ? widget.despesa!.valor.toStringAsFixed(2)
          : '',
    );
    if (widget.despesa != null) {
      _categoriaIdSelecionada = widget.despesa!.categoria.id;
      _inicializouCategoria = true;
    }
    _descricaoCtrl.addListener(_onDescricaoChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _descricaoCtrl.removeListener(_onDescricaoChanged);
    _descricaoCtrl.dispose();
    _valorCtrl.dispose();
    super.dispose();
  }

  List<CategoriaDespesa> _obterCategorias(List<CategoriaDespesa>? categoriasProvider) {
    if (categoriasProvider != null && categoriasProvider.isNotEmpty) {
      return categoriasProvider;
    }
    return widget.categorias ?? const [];
  }

  void _onDescricaoChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final cats = _obterCategorias(
        ref.read(categoriasDespesaProvider).value,
      );
      if (cats.isEmpty) return;
      final novoId = resolverCategoriaId(cats, _descricaoCtrl.text);
      if (novoId != null && novoId != _categoriaIdSelecionada) {
        setState(() => _categoriaIdSelecionada = novoId);
      }
    });
  }

  Future<void> _salvar(List<CategoriaDespesa> categorias) async {
    final descricao = _descricaoCtrl.text.trim();
    final valor = parseMoeda(_valorCtrl.text);

    if (descricao.isEmpty || valor <= 0 || _categoriaIdSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha todos os campos')),
      );
      return;
    }

    final idx = categorias.indexWhere((c) => c.id == _categoriaIdSelecionada);
    if (idx == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Categoria não encontrada')),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final d = Despesa(
        id: widget.despesa?.id ?? '',
        usuarioId: widget.despesa?.usuarioId ?? '',
        categoria: categorias[idx],
        descricao: descricao,
        valor: valor,
        data: widget.despesa?.data ?? DateTime.now(),
      );

      if (widget.isEditing) {
        await ref.read(despesasMesProvider.notifier).atualizarDespesa(d);
      } else {
        await ref.read(despesasMesProvider.notifier).criarDespesa(d);
      }

      widget.onSave();
      if (mounted) navigator.pop();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Não foi possível salvar a despesa: $e'),
          ),
        );
      }
    }
  }

  Future<void> _handleDelete() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      if (widget.onDelete != null) {
        await widget.onDelete!.call();
      } else if (widget.despesa != null) {
        final confirmed = await context.showDeleteConfirmationBottomSheet(
          itemName: 'despesa',
        );
        if (confirmed && mounted) {
          await ref
              .read(despesasMesProvider.notifier)
              .deletarDespesa(widget.despesa!.id);
          if (mounted) navigator.pop();
        }
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Erro ao deletar despesa: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriasAsync = ref.watch(categoriasDespesaProvider);
    final categorias = _obterCategorias(categoriasAsync.value);
    final isSaving = ref.watch(despesasMesProvider).isLoading;

    if (!_inicializouCategoria && categorias.isNotEmpty) {
      _inicializouCategoria = true;
      _categoriaIdSelecionada = widget.isEditing
          ? widget.despesa!.categoria.id
          : resolverCategoriaId(categorias, _descricaoCtrl.text);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClinicalTextField(
          controller: _descricaoCtrl,
          hintText: 'Ex: Uber para o hospital',
          icon: Icons.description_outlined,
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorCtrl,
          hintText: 'Valor (R\$)',
          icon: Icons.attach_money,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 16),
        CategoriaDropdown(
          categorias: categorias,
          selectedId: _categoriaIdSelecionada,
          isLoading: categoriasAsync.isLoading && categorias.isEmpty,
          onChanged: (id) => setState(() => _categoriaIdSelecionada = id),
        ),
        const SizedBox(height: 24),
        FormSaveButton(
          isSaving: isSaving,
          onPressed: () => _salvar(categorias),
          label: widget.isEditing ? 'Salvar' : 'Adicionar',
        ),
        if (widget.isEditing && (widget.onDelete != null || widget.despesa != null)) ...[
          const SizedBox(height: 12),
          FormDeleteButton(onPressed: _handleDelete),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
