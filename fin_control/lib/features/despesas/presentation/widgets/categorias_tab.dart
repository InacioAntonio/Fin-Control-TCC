import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/delete_categoria_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/presentation/widgets/add_categoria_form.dart';
import 'package:fin_control/shared/mixins/authenticated_user_mixin.dart';

class CategoriasTab extends StatefulWidget {
  const CategoriasTab({super.key});

  @override
  State<CategoriasTab> createState() => _CategoriasTabState();
}

class _CategoriasTabState extends State<CategoriasTab>
    with AuthenticatedUserMixin {
  final _getCategorias = getIt<GetCategoriasUseCase>();
  final _deleteCategoria = getIt<DeleteCategoriaUseCase>();

  List<CategoriaDespesa> _categorias = [];
  bool _isLoading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _loadCategorias();
  }

  Future<void> _loadCategorias() async {
    setState(() {
      _isLoading = true;
      _erro = null;
    });
    try {
      final userId = await getUserId();
      final data = await _getCategorias(userId);
      if (mounted) {
        setState(() => _categorias = data);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _erro = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAddModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: const AddCategoriaForm(),
      ),
    ).then((salvou) {
      if (salvou == true) _loadCategorias();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_erro != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Erro ao carregar categorias',
              style: AppTypography.body.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _loadCategorias,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    if (_categorias.isEmpty) {
      return Center(
        child: Text(
          'Nenhuma categoria encontrada.',
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
      );
    }

    return Stack(
      children: [
        ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: _categorias.length,
          itemBuilder: (context, index) {
            final cat = _categorias[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    cat.nome,
                    style: AppTypography.label.copyWith(
                      color: AppColors.onSurface,
                      fontSize: 16,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.error,
                    ),
                    onPressed: () => _delete(cat.id),
                  ),
                ],
              ),
            );
          },
        ),
        Positioned(
          right: 24,
          bottom: 24,
          child: FloatingActionButton(
            onPressed: _showAddModal,
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.add, color: AppColors.onPrimary),
          ),
        ),
      ],
    );
  }

  Future<void> _delete(String id) async {
    try {
      await _deleteCategoria(id);
      _loadCategorias();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao deletar: $e')));
      }
    }
  }
}
