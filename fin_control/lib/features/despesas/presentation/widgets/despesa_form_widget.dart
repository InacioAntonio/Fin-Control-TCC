import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/criar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/atualizar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/domain/services/classificador_despesa_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DespesaFormWidget extends StatefulWidget {
  final Despesa? despesa;
  final VoidCallback onSave;
  final List<CategoriaDespesa>? categorias;

  const DespesaFormWidget({
    super.key,
    this.despesa,
    required this.onSave,
    this.categorias,
  });

  bool get isEditing => despesa != null;

  @override
  State<DespesaFormWidget> createState() => _DespesaFormWidgetState();
}

class _DespesaFormWidgetState extends State<DespesaFormWidget> {
  late final TextEditingController _descricaoCtrl;
  late final TextEditingController _valorCtrl;

  final _classificador = ClassificadorDespesaService();
  final _getCategorias = getIt<GetCategoriasUseCase>();
  final _criarDespesa = getIt<CriarDespesaUseCase>();
  final _atualizarDespesa = getIt<AtualizarDespesaUseCase>();

  String get _userId {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw StateError('Usuário não autenticado');
    return user.id;
  }

  List<CategoriaDespesa> _categorias = [];
  String? _categoriaIdSelecionada;
  bool _isLoading = true;
  bool _isSaving = false;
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
    // Se categorias foram passadas, usa diretamente (sem loading)
    if (widget.categorias != null && widget.categorias!.isNotEmpty) {
      _usarCategoriasPassadas();
    } else {
      _loadCategorias();
    }
    _descricaoCtrl.addListener(_onDescricaoChanged);
  }

  void _usarCategoriasPassadas() {
    final categorias = widget.categorias!;
    String? idInicial;

    if (widget.isEditing) {
      idInicial = widget.despesa!.categoria.id;
    } else if (_descricaoCtrl.text.isNotEmpty) {
      idInicial = _resolverCategoriaId(categorias, _descricaoCtrl.text);
    }

    setState(() {
      _categorias = categorias;
      _categoriaIdSelecionada = idInicial;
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
      final novoId = _resolverCategoriaId(_categorias, _descricaoCtrl.text);
      if (novoId != null && novoId != _categoriaIdSelecionada) {
        setState(() => _categoriaIdSelecionada = novoId);
      }
    });
  }

  Future<void> _loadCategorias() async {
    try {
      final categorias = await _getCategorias(_userId);
      if (!mounted) return;

      String? idInicial;

      if (widget.isEditing) {
        idInicial = widget.despesa!.categoria.id;
      } else if (_descricaoCtrl.text.isNotEmpty) {
        idInicial = _resolverCategoriaId(categorias, _descricaoCtrl.text);
      }

      setState(() {
        _categorias = categorias;
        _categoriaIdSelecionada = idInicial;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Recarrega categorias se necessário (ex: após criar nova categoria)
  Future<void> _recarregarCategorias() async {
    if (widget.categorias != null) {
      // Se vieram de fora, recarrega do servidor
      await _loadCategorias();
    }
  }

  String? _resolverCategoriaId(
    List<CategoriaDespesa> categorias,
    String descricao,
  ) {
    final sugestao = _classificador.classificar(descricao);
    if (sugestao.isEmpty) return null;

    final encontrada = categorias.where(
      (c) => c.nome.toLowerCase() == sugestao.toLowerCase(),
    );
    if (encontrada.isNotEmpty) return encontrada.first.id;

    final outros = categorias.where((c) => c.nome.toLowerCase() == 'outros');
    if (outros.isNotEmpty) return outros.first.id;

    return categorias.isNotEmpty ? categorias.first.id : null;
  }

  Future<void> _salvar() async {
    final descricao = _descricaoCtrl.text.trim();
    final valor = double.tryParse(_valorCtrl.text.replaceAll(',', '.')) ?? 0;

    if (descricao.isEmpty || valor <= 0 || _categoriaIdSelecionada == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Preencha todos os campos')));
      return;
    }

    final categoriaIndex = _categorias.indexWhere(
      (c) => c.id == _categoriaIdSelecionada,
    );

    if (categoriaIndex == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Categoria não encontrada. Selecione outra.'),
        ),
      );
      return;
    }

    final categoria = _categorias[categoriaIndex];

    setState(() => _isSaving = true);

    final despesa = Despesa(
      id: widget.despesa?.id ?? '',
      usuarioId: _userId,
      categoria: categoria,
      descricao: descricao,
      valor: valor,
      data: widget.despesa?.data ?? DateTime.now(),
    );

    try {
      if (widget.isEditing) {
        await _atualizarDespesa(despesa);
      } else {
        await _criarDespesa(despesa);
      }

      widget.onSave();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHandle(),
          const SizedBox(height: 24),
          _buildTitle(),
          const SizedBox(height: 24),
          _buildDescricaoField(),
          const SizedBox(height: 16),
          _buildValorField(),
          const SizedBox(height: 16),
          _buildCategoriaDropdown(),
          const SizedBox(height: 24),
          _buildSalvarButton(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      widget.isEditing ? 'Editar Despesa' : 'Nova Despesa',
      style: AppTypography.headlineSm.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildDescricaoField() {
    return ClinicalTextField(
      controller: _descricaoCtrl,
      hintText: 'Ex: Uber para o hospital',
      icon: Icons.description_outlined,
    );
  }

  Widget _buildValorField() {
    return ClinicalTextField(
      controller: _valorCtrl,
      hintText: 'Valor (R\$)',
      icon: Icons.attach_money,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
    );
  }

  Widget _buildCategoriaDropdown() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return DropdownButtonFormField<String>(
      key: ValueKey('cat_$_categoriaIdSelecionada'),
      value: _categoriaIdSelecionada,
      decoration: InputDecoration(
        labelText: 'Categoria',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: _categorias.map((c) {
        return DropdownMenuItem<String>(value: c.id, child: Text(c.nome));
      }).toList(),
      onChanged: (id) => setState(() => _categoriaIdSelecionada = id),
    );
  }

  Widget _buildSalvarButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSaving ? null : () => _salvar(),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
                widget.isEditing ? 'Salvar' : 'Adicionar',
                style: AppTypography.label.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
      ),
    );
  }
}
