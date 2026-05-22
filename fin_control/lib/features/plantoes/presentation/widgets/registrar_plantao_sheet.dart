import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:intl/intl.dart';

class RegistrarPlantaoSheet extends StatefulWidget {
  final TipoServico? tipoServico;
  final VoidCallback? onSalvo;

  const RegistrarPlantaoSheet({super.key, this.tipoServico, this.onSalvo});

  @override
  State<RegistrarPlantaoSheet> createState() => _RegistrarPlantaoSheetState();
}

class _RegistrarPlantaoSheetState extends State<RegistrarPlantaoSheet> {
  final _registrarPlantao = getIt<RegistrarPlantaoUseCase>();
  final _getTiposServico = getIt<GetTiposServicoUseCase>();
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();

  late final TextEditingController _valorHoraCtrl;
  late final TextEditingController _quantidadeCtrl;
  final _obsCtrl = TextEditingController();

  DateTime _dataSelecionada = DateTime.now();
  TipoPlantao? _tipoPlantao;
  TipoServico? _tipoSelecionado;
  List<TipoServico> _tiposDisponiveis = [];
  bool _isSaving = false;
  bool _isLoadingTipos = false;

  @override
  void initState() {
    super.initState();
    _tipoSelecionado = widget.tipoServico;
    _valorHoraCtrl = TextEditingController(
      text: _tipoSelecionado?.valorServico.toStringAsFixed(2) ?? '',
    );
    _quantidadeCtrl = TextEditingController(text: '12');
    if (widget.tipoServico == null) {
      _carregarTiposServico();
    }
  }

  Future<void> _carregarTiposServico() async {
    setState(() => _isLoadingTipos = true);
    try {
      final usuario = await _getUsuarioAtual();
      if (usuario == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Usuário não autenticado')),
          );
        }
        return;
      }
      final tipos = await _getTiposServico(usuario.id);
      if (mounted) {
        setState(() {
          _tiposDisponiveis = tipos;
          _isLoadingTipos = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingTipos = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar hospitais: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _valorHoraCtrl.dispose();
    _quantidadeCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _selecionarData() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dataSelecionada,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) setState(() => _dataSelecionada = picked);
  }

  Future<void> _salvar() async {
    final tipoServico = widget.tipoServico ?? _tipoSelecionado;
    if (tipoServico == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione um hospital/local de trabalho'),
        ),
      );
      return;
    }

    final valorHora = parseMoeda(_valorHoraCtrl.text);
    final quantidade = parseMoeda(_quantidadeCtrl.text);

    if (valorHora <= 0 || quantidade <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha valor/hora e quantidade válidos'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _registrarPlantao(
        tipoServico: tipoServico,
        data: _dataSelecionada,
        quantidade: quantidade,
        valorHora: valorHora,
        tipoPlantao: _tipoPlantao,
        percentualDesconto: tipoServico.valorDesconto.round(),
        observacoes: _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
      );

      if (!mounted) return;
      Navigator.pop(context);
      widget.onSalvo?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Plantão registrado com sucesso!'),
          backgroundColor: AppColors.secondary,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao registrar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHandle(),
            const SizedBox(height: 20),
            _buildTitle(),
            const SizedBox(height: 24),
            if (widget.tipoServico == null) ...[
              _buildTipoServicoDropdown(),
              const SizedBox(height: 16),
            ],
            _buildDataPicker(),
            const SizedBox(height: 16),
            _buildTipoPlantaoDropdown(),
            const SizedBox(height: 16),
            _buildQuantidadeField(),
            const SizedBox(height: 16),
            _buildValorHoraField(),
            const SizedBox(height: 16),
            _buildObsField(),
            const SizedBox(height: 24),
            _buildSalvarButton(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Registrar Plantão',
          style: AppTypography.headlineSm.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        if (widget.tipoServico != null)
          Text(
            widget.tipoServico!.nome,
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  Widget _buildTipoServicoDropdown() {
    if (_isLoadingTipos) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Carregando hospitais...',
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return DropdownButtonFormField<TipoServico>(
      value: _tipoSelecionado,
      decoration: InputDecoration(
        labelText: 'Hospital / Local de trabalho',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      hint: const Text('Selecione'),
      items: _tiposDisponiveis.map((tipo) {
        return DropdownMenuItem(
          value: tipo,
          child: Text(
            '${tipo.nome}${tipo.local != null ? ' - ${tipo.local}' : ''}',
          ),
        );
      }).toList(),
      onChanged: (v) {
        setState(() {
          _tipoSelecionado = v;
          if (v != null) {
            _valorHoraCtrl.text = v.valorServico.toStringAsFixed(2);
          }
        });
      },
    );
  }

  Widget _buildDataPicker() {
    final dataFormatada = DateFormat('dd/MM/yyyy').format(_dataSelecionada);
    return InkWell(
      onTap: _selecionarData,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Data do Plantão',
                  style: AppTypography.label.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
                Text(dataFormatada, style: AppTypography.title),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipoPlantaoDropdown() {
    return DropdownButtonFormField<TipoPlantao>(
      value: _tipoPlantao,
      decoration: InputDecoration(
        labelText: 'Tipo de Plantão',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      hint: const Text('Selecione'),
      items: TipoPlantao.values.map((tipo) {
        return DropdownMenuItem(value: tipo, child: Text(tipo.label));
      }).toList(),
      onChanged: (v) => setState(() => _tipoPlantao = v),
    );
  }

  Widget _buildQuantidadeField() {
    return ClinicalTextField(
      controller: _quantidadeCtrl,
      hintText: 'Quantidade de horas (ex: 12)',
      icon: Icons.access_time,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
    );
  }

  Widget _buildValorHoraField() {
    return ClinicalTextField(
      controller: _valorHoraCtrl,
      hintText: 'Valor por hora (R\$)',
      icon: Icons.attach_money,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
    );
  }

  Widget _buildObsField() {
    return TextField(
      controller: _obsCtrl,
      maxLines: 2,
      decoration: InputDecoration(
        labelText: 'Observações (opcional)',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }

  Widget _buildSalvarButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _salvar,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
                'Salvar Plantão',
                style: AppTypography.title.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
