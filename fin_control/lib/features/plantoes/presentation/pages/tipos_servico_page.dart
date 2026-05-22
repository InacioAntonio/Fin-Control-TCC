import 'package:fin_control/core/di/injection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_servico_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/service_card.dart';

class TiposServicoPage extends StatefulWidget {
  const TiposServicoPage({super.key});

  @override
  State<TiposServicoPage> createState() => _TiposServicoPageState();
}

class _TiposServicoPageState extends State<TiposServicoPage> {
  final _getTiposServico = getIt<GetTiposServicoUseCase>();
  final _deleteTipoServico = getIt<DeleteTipoServicoUseCase>();
  final _registrarServico = getIt<RegistrarServicoUseCase>();

  String get _userId {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw StateError('Usuário não autenticado');
    return user.id;
  }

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
    ).then((_) => _loadTipos());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Lista de Serviços',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.onSurfaceVariant),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildFilterChips(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddModal,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: AppColors.onPrimary),
      ),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 2),
    );
  }

  Widget _buildFilterChips() {
    final filters = [
      'Todos',
      'Frequentes',
      'Contratos',
      'Projetos Fechados',
      'Por Hora',
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        children: filters.map((filter) {
          final isSelected = filter == 'Todos';
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(
                filter,
                style: AppTypography.label.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppColors.onPrimary : AppColors.onSurface,
                ),
              ),
              selected: isSelected,
              onSelected: (_) {},
              backgroundColor: AppColors.surfaceContainerLowest,
              selectedColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: isSelected
                      ? Colors.transparent
                      : AppColors.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              showCheckmark: false,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          );
        }).toList(),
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
        return _buildServiceCard(t);
      },
    );
  }

  Widget _buildServiceCard(TipoServico t) {
    return ServiceCard(
      tipoServico: t,
      onEdit: () => _showEditModal(t),
      onDelete: () => _delete(t.id),
      onRegistrarReceita: () => _showRegistrarReceitaModal(t),
    );
  }

  void _showRegistrarReceitaModal(TipoServico tipo) {
    final valorCtrl = TextEditingController(
      text: tipo.valorServico.toStringAsFixed(2),
    );
    final quantidadeCtrl = TextEditingController(text: '1');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Registrar Receita',
              style: AppTypography.headline.copyWith(
                fontSize: 20,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tipo.nome,
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            ClinicalTextField(
              controller: quantidadeCtrl,
              hintText: 'Quantidade (ex: horas, sessões)',
              icon: Icons.numbers,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
            ),
            const SizedBox(height: 16),
            ClinicalTextField(
              controller: valorCtrl,
              hintText: 'Valor recebido (R\$)',
              icon: Icons.attach_money,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                final valor = double.tryParse(
                  valorCtrl.text.replaceAll(',', '.'),
                );
                final qtd = double.tryParse(
                  quantidadeCtrl.text.replaceAll(',', '.'),
                );
                if (valor == null || qtd == null || qtd <= 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Preencha valores válidos')),
                  );
                  return;
                }
                try {
                  await _registrarServico(
                    tipoServico: tipo,
                    valorRecebido: valor,
                    quantidade: qtd,
                  );
                  // Invalida o cache do Dashboard para refletir os novos dados
                  if (getIt.isRegistered<DashboardController>()) {
                    getIt<DashboardController>().reset();
                  }
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Receita de R\$ ${valor.toStringAsFixed(2)} registrada!',
                        ),
                        backgroundColor: AppColors.secondary,
                      ),
                    );
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('Erro ao registrar: $e')),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Confirmar Receita',
                style: AppTypography.label.copyWith(color: AppColors.onPrimary),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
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
}

class _TipoServicoForm extends StatefulWidget {
  final TipoServico? tipoServico;
  final VoidCallback onSave;

  const _TipoServicoForm({this.tipoServico, required this.onSave});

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
  final _userId = Supabase.instance.client.auth.currentUser!.id;
  bool _isSaving = false;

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
    setState(() => _isSaving = true);

    try {
      final tipo = widget.tipoServico;
      if (widget.isEditing && tipo != null) {
        // Atualizar
        await _updateTipoServico(
          TipoServico(
            id: tipo.id,
            usuarioId: tipo.usuarioId,
            nome: _nomeCtrl.text,
            local: _localCtrl.text.isEmpty ? null : _localCtrl.text,
            valorServico: double.parse(_valorCtrl.text.replaceAll(',', '.')),
            valorDesconto: _descontoCtrl.text.isEmpty
                ? 0.0
                : double.parse(_descontoCtrl.text.replaceAll(',', '.')),
          ),
        );
      } else {
        // Criar
        await _createTipoServico(
          TipoServico(
            id: '',
            usuarioId: _userId,
            nome: _nomeCtrl.text,
            local: _localCtrl.text.isEmpty ? null : _localCtrl.text,
            valorServico: double.parse(_valorCtrl.text.replaceAll(',', '.')),
            valorDesconto: _descontoCtrl.text.isEmpty
                ? 0.0
                : double.parse(_descontoCtrl.text.replaceAll(',', '.')),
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
