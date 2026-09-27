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

class _DespesasPageState extends State<DespesasPage>
    with AutomaticKeepAliveClientMixin {
  final _listarDespesas = getIt<ListarDespesasUseCase>();
  final _deletarDespesa = getIt<DeletarDespesaUseCase>();
  final _getCategorias = getIt<GetCategoriasUseCase>();
  List<Despesa> _despesas = [];
  List<CategoriaDespesa> _categorias = [];
  bool _isLoading = true;
  bool _dadosCarregados = false;
  double _totalMes = 0;
  String? _categoriaMaiorGasto;
  double? _valorMaiorGasto;

  String get _userId =>
      Supabase.instance.client.auth.currentUser?.id ??
      (throw StateError('Não autenticado'));
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (!_dadosCarregados) _inicializarDados();
  }

  Future<void> _inicializarDados() async {
    setState(() => _isLoading = true);
    try {
      _categorias = await _getCategorias(_userId);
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

  Future<void> _confirmarDelete(String id) async {
    final confirmed = await context.showDeleteConfirmationBottomSheet(
      itemName: 'despesa',
    );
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
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: true,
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
                    const DespesaSearchBar(),
                    const SizedBox(height: 16),
                    const DespesaSmartHint(),
                    const SizedBox(height: 24),
                    DespesaListSection(
                      itemCount: _despesas.length > 5 ? 5 : _despesas.length,
                      itemBuilder: (i) => DespesaExpenseCard(
                        despesa: _despesas[i],
                        onEdit: () => _showFormModal(despesa: _despesas[i]),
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
