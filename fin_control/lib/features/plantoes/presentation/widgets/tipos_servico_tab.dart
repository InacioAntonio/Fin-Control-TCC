import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/service_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';

class TiposServicoTab extends StatefulWidget {
  const TiposServicoTab({super.key});

  @override
  State<TiposServicoTab> createState() => _TiposServicoTabState();
}

class _TiposServicoTabState extends State<TiposServicoTab> {
  final _getTiposServico = getIt<GetTiposServicoUseCase>();
  final _deleteTipoServico = getIt<DeleteTipoServicoUseCase>();
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();

  List<TipoServico> _tipos = [];
  bool _isLoading = true;
  String? _erro;

  Future<String> _getUserId() async {
    final user = await _getUsuarioAtual();
    if (user == null) throw StateError('Usuário não autenticado');
    return user.id;
  }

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
      final userId = await _getUserId();
      final data = await _getTiposServico(userId);
      if (mounted) {
        setState(() => _tipos = data);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _erro = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showAddModal() {
    _showFormModal(null);
  }

  void _showEditModal(TipoServico tipo) {
    _showFormModal(tipo);
  }

  void _showFormModal(TipoServico? tipo) {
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
        child: _TipoServicoForm(tipoServico: tipo, onSave: _loadTipos),
      ),
    );
  }

  Future<void> _delete(String id) async {
    try {
      await _deleteTipoServico(id);
      _loadTipos();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao deletar: $e')));
      }
    }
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

    if (_tipos.isEmpty) {
      return Center(
        child: Text(
          'Nenhum serviço encontrado.',
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
      );
    }

    return Stack(
      children: [
        ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: _tipos.length,
          itemBuilder: (context, index) {
            final t = _tipos[index];
            return ServiceCard(
              tipoServico: t,
              onEdit: () => _showEditModal(t),
              onDelete: () => _delete(t.id),
              onRegistrarReceita: () => _showRegistrarReceitaModal(t),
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

  void _showRegistrarReceitaModal(TipoServico tipo) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RegistrarPlantaoSheet(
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
}

class _TipoServicoForm extends StatefulWidget {
  const _TipoServicoForm({required this.onSave, this.tipoServico});

  final TipoServico? tipoServico;
  final VoidCallback onSave;

  bool get isEditing => tipoServico != null;

  @override
  State<_TipoServicoForm> createState() => _TipoServicoFormState();
}

class _TipoServicoFormState extends State<_TipoServicoForm> {
  late final TextEditingController _nomeCtrl;
  late final TextEditingController _localCtrl;
  late final TextEditingController _valorCtrl;
  late final TextEditingController _descontoCtrl;

  final _createTipoServico = getIt<CreateTipoServicoUseCase>();
  final _updateTipoServico = getIt<UpdateTipoServicoUseCase>();
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();

  bool _isSaving = false;

  Future<String> _getUserId() async {
    final user = await _getUsuarioAtual();
    if (user == null) throw StateError('Usuário não autenticado');
    return user.id;
  }

  @override
  void initState() {
    super.initState();
    final tipo = widget.tipoServico;
    _nomeCtrl = TextEditingController(text: tipo?.nome ?? '');
    _localCtrl = TextEditingController(text: tipo?.local ?? '');
    _valorCtrl = TextEditingController(
      text: tipo != null ? tipo.valorServico.toStringAsFixed(2) : '',
    );
    _descontoCtrl = TextEditingController(
      text: tipo != null && tipo.valorDesconto > 0
          ? tipo.valorDesconto.toStringAsFixed(2)
          : '',
    );
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _localCtrl.dispose();
    _valorCtrl.dispose();
    _descontoCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nomeCtrl.text.isEmpty || _valorCtrl.text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Por favor, preencha o Nome e o Valor Padrão.'),
          ),
        );
      }
      return;
    }

    final valorServico = double.tryParse(_valorCtrl.text.replaceAll(',', '.'));
    if (valorServico == null) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Valor inválido')));
      }
      return;
    }
    final valorDesconto = _descontoCtrl.text.isEmpty
        ? 0.0
        : double.tryParse(_descontoCtrl.text.replaceAll(',', '.')) ?? 0.0;

    setState(() => _isSaving = true);

    try {
      final tipo = widget.tipoServico;
      if (widget.isEditing && tipo != null) {
        await _updateTipoServico(
          TipoServico(
            id: tipo.id,
            usuarioId: tipo.usuarioId,
            nome: _nomeCtrl.text,
            local: _localCtrl.text.isEmpty ? null : _localCtrl.text,
            valorServico: valorServico,
            valorDesconto: valorDesconto,
          ),
        );
      } else {
        final userId = await _getUserId();
        await _createTipoServico(
          TipoServico(
            id: '',
            usuarioId: userId,
            nome: _nomeCtrl.text,
            local: _localCtrl.text.isEmpty ? null : _localCtrl.text,
            valorServico: valorServico,
            valorDesconto: valorDesconto,
          ),
        );
      }
      widget.onSave();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.isEditing ? 'Editar Serviço' : 'Novo Serviço',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 24),
        ClinicalTextField(
          controller: _nomeCtrl,
          hintText: 'Ex: Consultoria de UX',
          icon: Icons.work_outline,
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _localCtrl,
          hintText: 'Nome do Cliente ou "Remoto"',
          icon: Icons.business_center_outlined,
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorCtrl,
          hintText: 'Valor Padrão da Hora/Projeto (Ex: 150.00)',
          icon: Icons.attach_money,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _descontoCtrl,
          hintText: 'Desconto/Imposto Padrão % (Opcional)',
          icon: Icons.percent,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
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
                  'Salvar Serviço',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
