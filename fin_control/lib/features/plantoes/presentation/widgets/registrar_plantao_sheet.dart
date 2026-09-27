import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_form_widgets.dart';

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
    _valorHoraCtrl = TextEditingController(text: _tipoSelecionado?.valorServico.toStringAsFixed(2) ?? '');
    _quantidadeCtrl = TextEditingController(text: '12');
    if (widget.tipoServico == null) _carregarTiposServico();
  }

  Future<void> _carregarTiposServico() async {
    setState(() => _isLoadingTipos = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final usuario = await _getUsuarioAtual();
      if (usuario == null) {
        if (mounted) setState(() => _isLoadingTipos = false);
        return;
      }
      final tipos = await _getTiposServico(usuario.id);
      if (mounted) {
        setState(() {
          _tiposDisponiveis = tipos;
          _isLoadingTipos = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingTipos = false);
        messenger.showSnackBar(
          const SnackBar(content: Text('Não foi possível carregar os serviços.')),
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
        const SnackBar(content: Text('Selecione um hospital/local de trabalho')),
      );
      return;
    }
    final valorHora = parseMoeda(_valorHoraCtrl.text);
    final quantidade = parseMoeda(_quantidadeCtrl.text);
    if (valorHora <= 0 || quantidade <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha valor/hora e quantidade válidos')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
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
      widget.onSalvo?.call();
      if (mounted) {
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Plantão registrado com sucesso!'),
            backgroundColor: AppColors.secondary,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Não foi possível registrar o plantão. Tente novamente.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.tipoServico == null) ...[
          PlantaoTipoServicoDropdown(
            value: _tipoSelecionado,
            tiposDisponiveis: _tiposDisponiveis,
            isLoading: _isLoadingTipos,
            onChanged: (v) {
              setState(() {
                _tipoSelecionado = v;
                if (v != null) {
                  _valorHoraCtrl.text = v.valorServico.toStringAsFixed(2);
                }
              });
            },
          ),
          const SizedBox(height: 16),
        ],
        PlantaoDataPicker(
          dataSelecionada: _dataSelecionada,
          onTap: _selecionarData,
        ),
        const SizedBox(height: 16),
        PlantaoTipoDropdown(
          value: _tipoPlantao,
          onChanged: (v) => setState(() => _tipoPlantao = v),
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _quantidadeCtrl,
          labelText: 'Duração do Plantão',
          hintText: 'Ex: 12',
          helperText: 'Carga horária total cumprida no turno',
          suffixText: 'horas',
          icon: Icons.access_time,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorHoraCtrl,
          labelText: 'Valor por Hora',
          hintText: 'Ex: 120.00',
          helperText: 'Valor acordado por hora para este plantão (R\$)',
          icon: Icons.attach_money,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _obsCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Observações Clínicas / Escala (opcional)',
            hintText: 'Ex: Cobertura de plantão, troca de escala, setor...',
            helperText: 'Anotações sobre o plantão ou intercorrências',
          ),
        ),
        const SizedBox(height: 24),
        PlantaoSalvarButton(isSaving: _isSaving, onPressed: _salvar),
        const SizedBox(height: 16),
      ],
    );
  }
}
