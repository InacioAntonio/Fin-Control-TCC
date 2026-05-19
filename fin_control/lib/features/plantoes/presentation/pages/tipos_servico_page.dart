import 'package:fin_control/core/di/injection.dart';
import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';

class TiposServicoPage extends StatefulWidget {
  const TiposServicoPage({super.key});

  @override
  State<TiposServicoPage> createState() => _TiposServicoPageState();
}

class _TiposServicoPageState extends State<TiposServicoPage> {
  final _getTiposServico = getIt<GetTiposServicoUseCase>();
  final _deleteTipoServico = getIt<DeleteTipoServicoUseCase>();
  final _userId = Supabase.instance.client.auth.currentUser!.id;

  List<TipoServico> _tipos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTipos();
  }

  Future<void> _loadTipos() async {
    setState(() => _isLoading = true);
    try {
      final data = await _getTiposServico(_userId);
      setState(() => _tipos = data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar serviços: $e')),
        );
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
        child: const _AddTipoServicoForm(),
      ),
    ).then((_) => _loadTipos());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Locais e Serviços',
          style: AppTypography.headline.copyWith(fontSize: 20),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildList(),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddModal,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: AppColors.onPrimary),
      ),
    );
  }

  Widget _buildList() {
    if (_tipos.isEmpty) {
      return Center(
        child: Text(
          'Nenhum serviço encontrado.',
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _tipos.length,
      itemBuilder: (context, index) {
        final t = _tipos[index];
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.nome,
                    style: AppTypography.label.copyWith(
                      color: AppColors.onSurface,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${t.local ?? "Geral"} - R\$ ${t.valorServico.toStringAsFixed(2)}/h',
                    style: AppTypography.body.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error),
                onPressed: () => _delete(t.id),
              ),
            ],
          ),
        );
      },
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
}

class _AddTipoServicoForm extends StatefulWidget {
  const _AddTipoServicoForm();

  @override
  State<_AddTipoServicoForm> createState() => _AddTipoServicoFormState();
}

class _AddTipoServicoFormState extends State<_AddTipoServicoForm> {
  final _nomeCtrl = TextEditingController();
  final _localCtrl = TextEditingController();
  final _valorCtrl = TextEditingController();

  final _createTipoServico = getIt<CreateTipoServicoUseCase>();
  final _userId = Supabase.instance.client.auth.currentUser!.id;
  bool _isSaving = false;

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _localCtrl.dispose();
    _valorCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nomeCtrl.text.isEmpty || _valorCtrl.text.isEmpty) return;
    setState(() => _isSaving = true);

    try {
      await _createTipoServico(
        TipoServico(
          id: '',
          usuarioId: _userId,
          nome: _nomeCtrl.text,
          local: _localCtrl.text.isEmpty ? null : _localCtrl.text,
          valorServico: double.parse(_valorCtrl.text.replaceAll(',', '.')),
          valorDesconto: 0.0,
        ),
      );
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
          'Novo Local / Serviço',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 24),
        ClinicalTextField(
          controller: _nomeCtrl,
          hintText: 'Ex: Plantão Diurno',
          icon: Icons.medical_services_outlined,
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _localCtrl,
          hintText: 'Ex: Hospital São Lucas',
          icon: Icons.location_city_outlined,
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorCtrl,
          hintText: 'Valor (Ex: 150.00)',
          icon: Icons.attach_money,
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
                  'Salvar',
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
