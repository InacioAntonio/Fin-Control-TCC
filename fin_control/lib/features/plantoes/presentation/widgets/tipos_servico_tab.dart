import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/service_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipo_servico_form.dart';
import 'package:fin_control/shared/mixins/authenticated_user_mixin.dart';

class TiposServicoTab extends StatefulWidget {
  const TiposServicoTab({super.key});

  @override
  State<TiposServicoTab> createState() => _TiposServicoTabState();
}

class _TiposServicoTabState extends State<TiposServicoTab>
    with AuthenticatedUserMixin {
  final _getTiposServico = getIt<GetTiposServicoUseCase>();
  final _deleteTipoServico = getIt<DeleteTipoServicoUseCase>();
  List<TipoServico> _tipos = [];
  bool _isLoading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _loadTipos();
  }

  Future<void> _loadTipos() async {
    setState(() {
      _isLoading = true;
      _erro = null;
    });
    try {
      final userId = await getUserId();
      final data = await _getTiposServico(userId);
      if (mounted) setState(() => _tipos = data);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar a lista de serviços.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showFormModal(TipoServico? tipo) {
    context.showAppBottomSheet<void>(
      title: tipo != null ? 'Editar Serviço' : 'Novo Serviço',
      child: TipoServicoForm(tipoServico: tipo, onSave: _loadTipos),
    );
  }

  void _showRegistrarReceitaModal(TipoServico tipo) {
    context.showAppBottomSheet<void>(
      title: 'Registrar Plantão',
      subtitle: tipo.nome,
      child: RegistrarPlantaoSheet(
        tipoServico: tipo,
        onSalvo: () {
          _loadTipos();
          if (getIt.isRegistered<DashboardController>()) {
            getIt<DashboardController>().reset();
          }
        },
      ),
    );
  }

  Future<void> _delete(String id) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _deleteTipoServico(id);
      await _loadTipos();
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Não foi possível remover o serviço. Tente novamente.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_erro != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Erro ao carregar serviços',
              style: AppTypography.body.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _loadTipos,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    return Stack(
      children: [
        if (_tipos.isEmpty)
          Center(
            child: Text(
              'Nenhum serviço encontrado.',
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          )
        else
          ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: _tipos.length,
            itemBuilder: (_, i) => ServiceCard(
              tipoServico: _tipos[i],
              onEdit: () => _showFormModal(_tipos[i]),
              onDelete: () => _delete(_tipos[i].id),
              onRegistrarReceita: () => _showRegistrarReceitaModal(_tipos[i]),
            ),
          ),
        Positioned(
          right: 24,
          bottom: 24,
          child: FloatingActionButton.small(
            onPressed: () => _showFormModal(null),
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.add, color: AppColors.onPrimary),
          ),
        ),
      ],
    );
  }
}
