import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/criar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/atualizar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/presentation/widgets/categoria_resolver_mixin.dart';
import 'package:fin_control/features/despesas/presentation/widgets/categoria_dropdown.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DespesaFormWidget extends StatefulWidget {
  final Despesa? despesa;
  final VoidCallback onSave;
  final List<CategoriaDespesa>? categorias;
  final VoidCallback? onDelete;
  const DespesaFormWidget({
    super.key,
    this.despesa,
    required this.onSave,
    this.categorias,
    this.onDelete,
  });
  bool get isEditing => despesa != null;

  @override
  State<DespesaFormWidget> createState() => _DespesaFormWidgetState();
}

class _DespesaFormWidgetState extends State<DespesaFormWidget>
    with CategoriaResolverMixin {
  late final TextEditingController _descricaoCtrl, _valorCtrl;
  final _getCategorias = getIt<GetCategoriasUseCase>();
  final _criarDespesa = getIt<CriarDespesaUseCase>();
  final _atualizarDespesa = getIt<AtualizarDespesaUseCase>();
  String get _userId =>
      Supabase.instance.client.auth.currentUser?.id ??
      (throw StateError('Não autenticado'));
  List<CategoriaDespesa> _categorias = [];
  String? _categoriaIdSelecionada;
  bool _isLoading = true, _isSaving = false;
  Timer? _debounce;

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
    if (widget.categorias != null && widget.categorias!.isNotEmpty) {
      _usarCategoriasPassadas();
    } else {
      _loadCategorias();
    }
    _descricaoCtrl.addListener(_onDescricaoChanged);
  }

  void _usarCategoriasPassadas() {
    setState(() {
      _categorias = widget.categorias!;
      _categoriaIdSelecionada = widget.isEditing
          ? widget.despesa!.categoria.id
          : resolverCategoriaId(_categorias, _descricaoCtrl.text);
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _descricaoCtrl.removeListener(_onDescricaoChanged);
    _descricaoCtrl.dispose();
    _valorCtrl.dispose();
    super.dispose();
  }

  void _onDescricaoChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted || _categorias.isEmpty) return;
      final novoId = resolverCategoriaId(_categorias, _descricaoCtrl.text);
      if (novoId != null && novoId != _categoriaIdSelecionada) {
        setState(() => _categoriaIdSelecionada = novoId);
      }
    });
  }

  Future<void> _loadCategorias() async {
    try {
      final cats = await _getCategorias(_userId);
      if (!mounted) return;
      setState(() {
        _categorias = cats;
        _categoriaIdSelecionada = widget.isEditing
            ? widget.despesa!.categoria.id
            : resolverCategoriaId(cats, _descricaoCtrl.text);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _salvar() async {
    final descricao = _descricaoCtrl.text.trim();
    final valor = parseMoeda(_valorCtrl.text);
    if (descricao.isEmpty || valor <= 0 || _categoriaIdSelecionada == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Preencha todos os campos')));
      return;
    }
    final idx = _categorias.indexWhere((c) => c.id == _categoriaIdSelecionada);
    if (idx == -1) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Categoria não encontrada')));
      return;
    }
    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final d = Despesa(
        id: widget.despesa?.id ?? '',
        usuarioId: _userId,
        categoria: _categorias[idx],
        descricao: descricao,
        valor: valor,
        data: widget.despesa?.data ?? DateTime.now(),
      );
      if (widget.isEditing) {
        await _atualizarDespesa(d);
      } else {
        await _criarDespesa(d);
      }
      widget.onSave();
      if (mounted) navigator.pop();
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
        messenger.showSnackBar(
          const SnackBar(content: Text('Não foi possível salvar a despesa. Tente novamente.')),
        );
      }
    }
  }

  Future<void> _confirmarDelete() async {
    final confirmed = await context.showDeleteConfirmationBottomSheet(
      itemName: 'despesa',
    );
    if (confirmed) {
      widget.onDelete?.call();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          categorias: _categorias,
          selectedId: _categoriaIdSelecionada,
          isLoading: _isLoading,
          onChanged: (id) => setState(() => _categoriaIdSelecionada = id),
        ),
        const SizedBox(height: 24),
        FormSaveButton(
          isSaving: _isSaving,
          onPressed: _salvar,
          label: widget.isEditing ? 'Salvar' : 'Adicionar',
        ),
        if (widget.isEditing && widget.onDelete != null) ...[
          const SizedBox(height: 12),
          FormDeleteButton(onPressed: _confirmarDelete),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
