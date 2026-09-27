import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/listar_despesas_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/deletar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_summary_card.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_expense_card.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_form_widget.dart';
import 'package:fin_control/features/despesas/presentation/widgets/despesa_sections.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/controllers/financeiro_dashboard_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DespesasPage extends StatefulWidget {
  const DespesasPage({super.key});

  @override
  State<DespesasPage> createState() => _DespesasPageState();
}

class _DespesasPageState extends State<DespesasPage> with AutomaticKeepAliveClientMixin {
  final _listarDespesas = getIt<ListarDespesasUseCase>();
  final _deletarDespesa = getIt<DeletarDespesaUseCase>();
  final _getCategorias = getIt<GetCategoriasUseCase>();
  final _searchCtrl = TextEditingController();
  List<Despesa> _despesas = [];
  List<CategoriaDespesa> _categorias = [];
  bool _isLoading = true;
  bool _dadosCarregados = false;
  bool _verTodas = false;
  double _totalMes = 0;
  String? _categoriaMaiorGasto;
  double? _valorMaiorGasto;

  String get _userId => Supabase.instance.client.auth.currentUser?.id ?? (throw StateError('Não autenticado'));
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (!_dadosCarregados) _inicializarDados();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Despesa> get _despesasFiltradas {
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) return _despesas;
    return _despesas.where((d) {
      return d.descricao.toLowerCase().contains(query) ||
          d.categoria.nome.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _inicializarDados() async {
    setState(() => _isLoading = true);
    try {
      _categorias = await _getCategorias(_userId);
      await _loadDespesas();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível inicializar os dados de despesas.')),
        );
      }
    }
  }

  void _invalidarDashboardCache() {
    if (getIt.isRegistered<DashboardController>()) getIt<DashboardController>().reset();
    if (getIt.isRegistered<FinanceiroDashboardController>()) {
      getIt<FinanceiroDashboardController>().notificarNovaDespesa();
    }
  }

  Future<void> _loadDespesas() async {
    setState(() => _isLoading = true);
    _invalidarDashboardCache();
    try {
      final data = await _listarDespesas(_userId);
      if (!mounted) return;
      data.sort((a, b) => b.data.compareTo(a.data));
      setState(() {
        _despesas = data;
        _calcularResumo();
        _dadosCarregados = true;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível carregar as despesas.')),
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
    _totalMes = _despesas.fold(0, (s, d) => s + d.valor);
    final cats = <String, double>{};
    for (final d in _despesas) {
      cats[d.categoria.nome] = (cats[d.categoria.nome] ?? 0) + d.valor;
    }
    final maior = cats.entries.reduce((a, b) => a.value > b.value ? a : b);
    _categoriaMaiorGasto = maior.key;
    _valorMaiorGasto = maior.value;
  }

  Future<void> _deletar(String id) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _deletarDespesa(id);
      await _loadDespesas();
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Não foi possível excluir a despesa. Tente novamente.')),
        );
      }
    }
  }

  Future<void> _confirmarDelete(String id) async {
    final confirmed = await context.showDeleteConfirmationBottomSheet(itemName: 'despesa');
    if (confirmed) _deletar(id);
  }

  void _showFormModal({Despesa? despesa}) {
    context.showAppBottomSheet(
      title: despesa != null ? 'Editar Despesa' : 'Nova Despesa',
      child: DespesaFormWidget(
        despesa: despesa,
        onSave: _loadDespesas,
        categorias: _categorias,
        onDelete: despesa != null ? () => _confirmarDelete(despesa.id) : null,
      ),
    ).then((_) => _loadDespesas());
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final lista = _despesasFiltradas;
    final isSearching = _searchCtrl.text.trim().isNotEmpty;
    final showAll = _verTodas || isSearching;
    final displayCount = showAll ? lista.length : (lista.length > 5 ? 5 : lista.length);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'Gestão de Despesas',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.onSurface),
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
                    DespesaSearchBar(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      onClear: () => setState(() {}),
                    ),
                    const SizedBox(height: 16),
                    const DespesaSmartHint(),
                    const SizedBox(height: 24),
                    DespesaListSection(
                      itemCount: displayCount,
                      isShowingAll: showAll,
                      showToggleButton: lista.length > 5 && !isSearching,
                      onVerTodas: () => setState(() => _verTodas = !_verTodas),
                      itemBuilder: (i) => DespesaExpenseCard(
                        despesa: lista[i],
                        onEdit: () => _showFormModal(despesa: lista[i]),
                      ),
                    ),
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
}
