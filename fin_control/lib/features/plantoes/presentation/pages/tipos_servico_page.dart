import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/service_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipo_servico_form.dart';

class TiposServicoPage extends StatefulWidget {
  const TiposServicoPage({super.key});

  @override
  State<TiposServicoPage> createState() => _TiposServicoPageState();
}

class _TiposServicoPageState extends State<TiposServicoPage> {
  final _getTiposServico = getIt<GetTiposServicoUseCase>();
  final _deleteTipoServico = getIt<DeleteTipoServicoUseCase>();
  String get _userId => Supabase.instance.client.auth.currentUser?.id ?? (throw StateError('Não autenticado'));
  List<TipoServico> _tipos = [];
  bool _isLoading = true;

  @override
  void initState() { super.initState(); _loadTipos(); }

  Future<void> _loadTipos() async {
    setState(() => _isLoading = true);
    try { final data = await _getTiposServico(_userId); if (mounted) setState(() => _tipos = data); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao carregar: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  void _showFormModal(TipoServico? tipo) {
    context.showAppBottomSheet(title: tipo != null ? 'Editar Serviço' : 'Novo Serviço',
        child: TipoServicoForm(tipoServico: tipo, onSave: _loadTipos)).then((_) => _loadTipos());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: AppColors.surface,
      appBar: AppBar(title: Text('Lista de Serviços', style: AppTypography.headline.copyWith(fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent, elevation: 0, iconTheme: const IconThemeData(color: AppColors.onSurface)),
      body: Column(children: [
        _buildFilterChips(),
        Expanded(child: _isLoading ? const Center(child: CircularProgressIndicator())
            : _tipos.isEmpty
                ? Center(child: Text('Nenhum serviço encontrado.', style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)))
                : ListView.builder(padding: const EdgeInsets.all(24), itemCount: _tipos.length,
                    itemBuilder: (_, i) => ServiceCard(tipoServico: _tipos[i],
                      onEdit: () => _showFormModal(_tipos[i]), onDelete: () => _delete(_tipos[i].id),
                      onRegistrarReceita: () => _showRegistrarReceitaModal(_tipos[i]),
                      onVerPendentes: () => Navigator.pushNamed(context, AppRoutes.plantoesPendentes, arguments: _tipos[i]).then((_) => _loadTipos())))),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: () => _showFormModal(null),
          backgroundColor: AppColors.primary, child: const Icon(Icons.add, color: AppColors.onPrimary)),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 2),
    );
  }

  Widget _buildFilterChips() {
    const filters = ['Todos', 'Frequentes', 'Contratos', 'Projetos Fechados', 'Por Hora'];
    return SingleChildScrollView(scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Row(children: filters.map((f) {
          final sel = f == 'Todos';
          return Padding(padding: const EdgeInsets.only(right: 8), child: FilterChip(
            label: Text(f, style: AppTypography.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600,
                color: sel ? AppColors.onPrimary : AppColors.onSurface)),
            selected: sel, onSelected: (_) {}, backgroundColor: AppColors.surfaceContainerLowest,
            selectedColor: AppColors.primary, showCheckmark: false,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: sel ? Colors.transparent : AppColors.outlineVariant.withValues(alpha: 0.3))),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8))); }).toList()));
  }

  void _showRegistrarReceitaModal(TipoServico tipo) {
    context.showAppBottomSheet(title: 'Registrar Plantão', subtitle: tipo.nome,
      child: RegistrarPlantaoSheet(tipoServico: tipo, onSalvo: () {
        _loadTipos(); if (getIt.isRegistered<DashboardController>()) getIt<DashboardController>().reset(); }));
  }

  Future<void> _delete(String id) async {
    try { await _deleteTipoServico(id); _loadTipos(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao deletar: $e'))); }
  }
}
