import 'package:fin_control/core/di/injection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Decorative BG element
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(100),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header (Icon + Title + Subtitle)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.nome,
                            style: AppTypography.headlineSm.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.person_outline,
                                size: 14,
                                color: AppColors.outline,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                t.local != null && t.local!.isNotEmpty
                                    ? 'Cliente: ${t.local}'
                                    : 'Remoto',
                                style: AppTypography.body.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.15,
                          ),
                        ),
                      ),
                      child: Icon(
                        _getIconForServiceName(t.nome),
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Tags
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildTag('Cobrança Padrão'),
                    if (t.valorDesconto > 0)
                      _buildTag('Desconto ${t.valorDesconto.toInt()}%'),
                  ],
                ),

                const SizedBox(height: 24),

                // Footer (Value + CTA)
                Container(
                  padding: const EdgeInsets.only(top: 16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.15),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Valor Base',
                            style: AppTypography.label.copyWith(
                              color: AppColors.outline,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'R\$ ${t.valorServico.toStringAsFixed(2)}',
                            style: AppTypography.headlineSm.copyWith(
                              color: AppColors.secondary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      // CTA Button
                      Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.gradStart, AppColors.gradEnd],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap:
                                () {}, // TODO: Navigate to register specific receipt
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.add_circle_outline,
                                    color: AppColors.onPrimary,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Registrar Receita',
                                    style: AppTypography.label.copyWith(
                                      color: AppColors.onPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Delete action overlay (Top left to not overlap with primary content, or we keep it as a long press/swipe. For simplicity, we add a small trash icon at the very top right edge, next to the decorative element)
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              color: AppColors.error.withValues(alpha: 0.7),
              onPressed: () => _delete(t.id),
              tooltip: 'Deletar Serviço',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        text,
        style: AppTypography.label.copyWith(
          color: AppColors.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  IconData _getIconForServiceName(String name) {
    final n = name.toLowerCase();
    if (n.contains('software') || n.contains('dev') || n.contains('código')) {
      return Icons.laptop_mac;
    }
    if (n.contains('design') || n.contains('arte') || n.contains('foto')) {
      return Icons.palette;
    }
    if (n.contains('mentoria') || n.contains('aula') || n.contains('curso')) {
      return Icons.school;
    }
    return Icons.work_outline;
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
  final _descontoCtrl = TextEditingController();

  final _createTipoServico = getIt<CreateTipoServicoUseCase>();
  final _userId = Supabase.instance.client.auth.currentUser!.id;
  bool _isSaving = false;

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
          const SnackBar(content: Text('Por favor, preencha o Nome e o Valor Padrão.')),
        );
      }
      return;
    }
    setState(() => _isSaving = true);

    try {
      await _createTipoServico(
        TipoServico(
          id: '',
          usuarioId: _userId,
          nome: _nomeCtrl.text,
          local: _localCtrl.text.isEmpty ? null : _localCtrl.text,
          valorServico: double.parse(_valorCtrl.text.replaceAll(',', '.')),
          valorDesconto: _descontoCtrl.text.isEmpty ? 0.0 : double.parse(_descontoCtrl.text.replaceAll(',', '.')),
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
          'Novo Serviço',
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
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _descontoCtrl,
          hintText: 'Desconto/Imposto Padrão % (Opcional)',
          icon: Icons.percent,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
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
