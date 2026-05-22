import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/listar_despesas_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/deletar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_summary_card.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_expense_card.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_form_widget.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DespesasPage extends StatefulWidget {
  const DespesasPage({super.key});

  @override
  State<DespesasPage> createState() => _DespesasPageState();
}

class _DespesasPageState extends State<DespesasPage>
    with AutomaticKeepAliveClientMixin {
  final _listarDespesas = getIt<ListarDespesasUseCase>();
  final _deletarDespesa = getIt<DeletarDespesaUseCase>();
  final _getCategorias = getIt<GetCategoriasUseCase>();

  String get _userId {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw StateError('Usuário não autenticado');
    return user.id;
  }

  List<Despesa> _despesas = [];
  List<CategoriaDespesa> _categorias = [];
  bool _isLoading = true;
  bool _dadosCarregados = false;
  double _totalMes = 0;
  String? _categoriaMaiorGasto;
  double? _valorMaiorGasto;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // Só carrega dados na primeira vez
    if (!_dadosCarregados) {
      _inicializarDados();
    }
  }

  Future<void> _inicializarDados() async {
    setState(() => _isLoading = true);
    try {
      // Carrega categorias para usar no form
      final categorias = await _getCategorias(_userId);
      _categorias = categorias;
      await _loadDespesas();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao inicializar: $e')));
      }
    }
  }

  void _invalidarDashboardCache() {
    if (getIt.isRegistered<DashboardController>()) {
      getIt<DashboardController>().reset();
    }
  }

  Future<void> _loadDespesas() async {
    setState(() => _isLoading = true);
    _invalidarDashboardCache();
    try {
      final data = await _listarDespesas(_userId);
      setState(() {
        _despesas = data;
        _calcularResumo();
        _dadosCarregados = true;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar despesas: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _calcularResumo() {
    if (_despesas.isEmpty) {
      _totalMes = 0;
      _categoriaMaiorGasto = null;
      _valorMaiorGasto = null;
      return;
    }

    _totalMes = _despesas.fold(0, (sum, d) => sum + d.valor);

    final categorias = <String, double>{};
    for (final despesa in _despesas) {
      categorias[despesa.categoria.nome] =
          (categorias[despesa.categoria.nome] ?? 0) + despesa.valor;
    }

    final maior = categorias.entries.reduce(
      (a, b) => a.value > b.value ? a : b,
    );
    _categoriaMaiorGasto = maior.key;
    _valorMaiorGasto = maior.value;
  }

  Future<void> _deletar(String id) async {
    try {
      await _deletarDespesa(id);
      _loadDespesas();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao deletar: $e')));
      }
    }
  }

  void _confirmarDelete(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar exclusão'),
        content: const Text('Deseja realmente excluir esta despesa?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deletar(id);
            },
            child: const Text(
              'Excluir',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  void _showFormModal({Despesa? despesa}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DespesaFormWidget(
        despesa: despesa,
        onSave: _loadDespesas,
        categorias: _categorias,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Necessário para AutomaticKeepAliveClientMixin
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Gestão de Despesas',
          style: AppTypography.headlineSm.copyWith(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.more_vert), onPressed: () {}),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDespesas,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DespesaSummaryCard(
                      totalMes: _totalMes,
                      categoriaMaiorGasto: _categoriaMaiorGasto,
                      valorMaiorGasto: _valorMaiorGasto,
                    ),
                    const SizedBox(height: 24),
                    _buildSearchBar(),
                    const SizedBox(height: 16),
                    _buildSmartHint(),
                    const SizedBox(height: 24),
                    _buildRecentExpenses(),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: () => _showFormModal(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: AppColors.onPrimary),
      ),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 1),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Icon(Icons.search, color: AppColors.outline),
          ),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar despesas...',
                hintStyle: AppTypography.body.copyWith(
                  color: AppColors.outline,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartHint() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: AppTypography.body.copyWith(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                  height: 1.5,
                ),
                children: const [
                  TextSpan(
                    text: 'Categorização inteligente ativa. Despesas contendo ',
                  ),
                  TextSpan(
                    text: 'UBER',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ', '),
                  TextSpan(
                    text: 'IFOOD',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ' ou '),
                  TextSpan(
                    text: 'FARMÁCIA',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ' são classificadas automaticamente.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentExpenses() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recentes',
              style: AppTypography.headlineSm.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                'VER TODAS',
                style: AppTypography.label.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ..._despesas
            .take(5)
            .map(
              (d) => DespesaExpenseCard(
                despesa: d,
                onEdit: () => _showFormModal(despesa: d),
                onDelete: () => _confirmarDelete(d.id),
              ),
            ),
      ],
    );
  }
}
