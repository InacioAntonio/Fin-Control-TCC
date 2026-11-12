import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/core/reactive/financeiro_sync_bridge.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/features/plantoes/domain/entities/resultado_registro_plantao.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/extensions/status_servico_extension.dart';
import 'package:fin_control/shared/widgets/molecules/confirmation_modal.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipo_servico_sheet.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_form_widgets.dart';

final _plantaoSchema = z.object({
  'tipoServico': z.required<TipoServico>(
    'Selecione um hospital ou local de trabalho',
  ),
  'quantidade': z
      .number('Informe a duração do plantão')
      .positive('A duração do plantão deve ser maior que zero (ex: 12h)'),
  'valor': z
      .number('Preencha o valor do plantão')
      .positive('Preencha o valor do plantão (total ou por hora)'),
});

class RegistrarPlantaoSheet extends ConsumerStatefulWidget {
  final TipoServico? tipoServico;
  final VoidCallback? onSalvo;
  const RegistrarPlantaoSheet({super.key, this.tipoServico, this.onSalvo});

  @override
  ConsumerState<RegistrarPlantaoSheet> createState() =>
      _RegistrarPlantaoSheetState();
}

class _RegistrarPlantaoSheetState extends ConsumerState<RegistrarPlantaoSheet> {
  late final TextEditingController _valorTotalCtrl;
  late final TextEditingController _valorHoraCtrl;
  late final TextEditingController _quantidadeCtrl;
  final _colegaCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  DateTime _dataSelecionada = DateTime.now();
  TipoPlantao? _tipoPlantao;
  OrigemPlantao _origemPlantao = OrigemPlantao.fixo;
  TipoServico? _tipoSelecionado;
  Map<String, String> _errors = {};

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors.remove(field));
    }
  }

  @override
  void initState() {
    super.initState();
    _tipoSelecionado = widget.tipoServico;
    _quantidadeCtrl = TextEditingController(text: '12');

    final valorHoraBase = _tipoSelecionado?.valorServico ?? 0.0;
    if (valorHoraBase > 0) {
      _valorHoraCtrl = TextEditingController(
        text: valorHoraBase.toStringAsFixed(2),
      );
      _valorTotalCtrl = TextEditingController(
        text: (valorHoraBase * 12).toStringAsFixed(2),
      );
    } else {
      _valorHoraCtrl = TextEditingController();
      _valorTotalCtrl = TextEditingController();
    }
  }

  void _onTotalChanged(String text) {
    final total = parseMoeda(text);
    final horas = parseMoeda(_quantidadeCtrl.text);
    if (horas > 0 && total > 0) {
      final hora = total / horas;
      _valorHoraCtrl.text = hora.toStringAsFixed(2);
    } else if (text.trim().isEmpty) {
      _valorHoraCtrl.text = '';
    }
  }

  void _onHoraChanged(String text) {
    final hora = parseMoeda(text);
    final horas = parseMoeda(_quantidadeCtrl.text);
    if (horas > 0 && hora > 0) {
      final total = hora * horas;
      _valorTotalCtrl.text = total.toStringAsFixed(2);
    } else if (text.trim().isEmpty) {
      _valorTotalCtrl.text = '';
    }
  }

  void _onQuantidadeChanged(String text) {
    final horas = parseMoeda(text);
    final hora = parseMoeda(_valorHoraCtrl.text);
    final total = parseMoeda(_valorTotalCtrl.text);

    if (horas > 0) {
      if (hora > 0) {
        _valorTotalCtrl.text = (hora * horas).toStringAsFixed(2);
      } else if (total > 0) {
        _valorHoraCtrl.text = (total / horas).toStringAsFixed(2);
      }
    }
  }

  void _abrirCadastroServico() {
    context.showAppBottomSheet<void>(
      title: 'Novo Serviço',
      child: TipoServicoSheet(
        onSave: () {
          ref.invalidate(tiposServicoProvider);
          notificarMutacaoFinanceira(ref);
        },
      ),
    );
  }

  static void _noop(TipoServico? _) {}

  @override
  void dispose() {
    _valorTotalCtrl.dispose();
    _valorHoraCtrl.dispose();
    _quantidadeCtrl.dispose();
    _colegaCtrl.dispose();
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
    final quantidade = parseMoeda(_quantidadeCtrl.text);
    var valorHora = parseMoeda(_valorHoraCtrl.text);
    final valorTotal = parseMoeda(_valorTotalCtrl.text);

    if (valorHora <= 0 && valorTotal > 0 && quantidade > 0) {
      valorHora = valorTotal / quantidade;
    }

    final validation = _plantaoSchema.safeParse({
      'tipoServico': tipoServico,
      'quantidade': quantidade,
      'valor': valorTotal > 0 ? valorTotal : valorHora,
    });

    if (validation.hasErrors) {
      setState(() => _errors = validation.errors);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            validation.firstErrorMessage ?? 'Preencha os campos obrigatórios',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (tipoServico == null) return;

    final obsTexto = _obsCtrl.text.trim();
    final colegaTexto = _colegaCtrl.text.trim();
    String? observacoesFinais;

    if (_origemPlantao == OrigemPlantao.troca && colegaTexto.isNotEmpty) {
      if (obsTexto.isNotEmpty) {
        observacoesFinais = '$obsTexto (Troca/Cobertura com: $colegaTexto)';
      } else {
        observacoesFinais = 'Troca/Cobertura com: $colegaTexto';
      }
    } else if (obsTexto.isNotEmpty) {
      observacoesFinais = obsTexto;
    }

    // Guarda a chamada para reenviar com confirmação se o usuário aceitar o
    // aviso de plantão parecido. É só uma closure, não estado de carregamento.
    _registrar = ({required bool confirmarSemelhante}) => ref
        .read(registrarPlantaoProvider.notifier)
        .registrar(
          tipoServico: tipoServico,
          data: _dataSelecionada,
          quantidade: quantidade,
          valorHora: valorHora,
          tipoPlantao: _tipoPlantao,
          origemPlantao: _origemPlantao,
          percentualDesconto: tipoServico.valorDesconto.round(),
          observacoes: observacoesFinais,
          confirmarSemelhante: confirmarSemelhante,
        );
    unawaited(_registrar!(confirmarSemelhante: false));
  }

  Future<void> Function({required bool confirmarSemelhante})? _registrar;

  Future<void> _avisarPlantaoSemelhante(List<Servico> semelhantes) async {
    final confirmou = await context.showWarningConfirmation(
      title: 'Plantão parecido já cadastrado',
      description: _descricaoSemelhantes(semelhantes),
      confirmText: 'Cadastrar mesmo assim',
    );
    if (confirmou && mounted) {
      unawaited(_registrar?.call(confirmarSemelhante: true));
    }
  }

  static String _descricaoSemelhantes(List<Servico> semelhantes) {
    final dataFmt = DateFormat('dd/MM/yyyy');
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final primeiro = semelhantes.first;
    final itens = semelhantes
        .take(3)
        .map((s) {
          final status = s.status.label.toLowerCase();
          final statusCapitalizado =
              status[0].toUpperCase() + status.substring(1);
          return '• ${s.quantidade.toStringAsFixed(0)}h · '
              '${moeda.format(s.valorEsperado)} · $statusCapitalizado';
        })
        .join('\n');
    final extras = semelhantes.length > 3
        ? '\ne mais ${semelhantes.length - 3}'
        : '';
    return 'Você já tem um plantão em ${dataFmt.format(primeiro.data)} '
        'no ${primeiro.tipo.nome}:\n$itens$extras\n\n'
        'Quer cadastrar outro mesmo assim?';
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(registrarPlantaoProvider).isLoading;
    ref.listen(registrarPlantaoProvider, (prev, next) {
      final messenger = ScaffoldMessenger.of(context);
      final erro = next.error;
      if (next.hasError && erro != null) {
        messenger.showSnackBar(SnackBar(content: Text(mensagemAmigavel(erro))));
        return;
      }
      if (prev is! AsyncLoading) return;
      switch (next.value) {
        case PlantaoSemelhanteEncontrado(:final semelhantes):
          unawaited(_avisarPlantaoSemelhante(semelhantes));
        case PlantaoRegistrado():
          widget.onSalvo?.call();
          Navigator.of(context).pop();
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Plantão registrado com sucesso!'),
              backgroundColor: AppColors.secondary,
            ),
          );
        case null:
          break;
      }
    });
    final tiposAsync = widget.tipoServico == null
        ? ref.watch(tiposServicoProvider)
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.tipoServico == null && tiposAsync != null) ...[
          tiposAsync.when(
            loading: () => const PlantaoTipoServicoDropdown(
              tiposDisponiveis: [],
              onChanged: _noop,
              isLoading: true,
            ),
            error: (err, _) => PlantaoTipoServicoDropdown(
              tiposDisponiveis: const [],
              onChanged: _noop,
              errorMessage: 'Erro ao carregar hospitais.',
              onRetry: () =>
                  ref.read(tiposServicoProvider.notifier).recarregar(),
            ),
            data: (tipos) => PlantaoTipoServicoDropdown(
              value: _tipoSelecionado,
              tiposDisponiveis: tipos,
              errorText: _errors['tipoServico'],
              onCadastrarNovo: _abrirCadastroServico,
              onChanged: (v) {
                _clearError('tipoServico');
                setState(() {
                  _tipoSelecionado = v;
                  if (v != null && v.valorServico > 0) {
                    final horas = parseMoeda(_quantidadeCtrl.text);
                    final duracao = horas > 0 ? horas : 12.0;
                    _valorHoraCtrl.text = v.valorServico.toStringAsFixed(2);
                    _valorTotalCtrl.text = (v.valorServico * duracao)
                        .toStringAsFixed(2);
                  }
                });
              },
            ),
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
        PlantaoOrigemSelector(
          value: _origemPlantao,
          onChanged: (v) => setState(() => _origemPlantao = v),
        ),
        if (_origemPlantao == OrigemPlantao.troca) ...[
          const SizedBox(height: 12),
          ClinicalTextField(
            controller: _colegaCtrl,
            labelText: 'Médico(a) Substituído(a) / Colega',
            hintText: 'Ex: Dr. João, Dra. Maria...',
            helperText: 'Com quem você trocou ou quem você está cobrindo',
            icon: Icons.person_outline,
          ),
        ],
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _quantidadeCtrl,
          labelText: 'Duração do Plantão',
          hintText: 'Ex: 12',
          helperText: 'Carga horária total cumprida no turno',
          suffixText: 'horas',
          icon: Icons.access_time,
          errorText: _errors['quantidade'],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          onChanged: (v) {
            _clearError('quantidade');
            _onQuantidadeChanged(v);
          },
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorTotalCtrl,
          labelText: 'Valor Total do Plantão (Pacote)',
          hintText: 'Ex: 1200.00',
          helperText:
              'Valor fechado do plantão (R\$) — atualiza o valor/hora automaticamente',
          icon: Icons.payments_outlined,
          errorText: _errors['valor'],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          onChanged: (v) {
            _clearError('valor');
            _onTotalChanged(v);
          },
        ),
        const SizedBox(height: 16),
        ClinicalTextField(
          controller: _valorHoraCtrl,
          labelText: 'Valor por Hora',
          hintText: 'Ex: 100.00',
          helperText:
              'Valor calculado da hora (R\$/h) — ou informe manual para calcular o total',
          suffixText: 'R\$/h',
          icon: Icons.schedule,
          errorText: _errors['valor'],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          onChanged: (v) {
            _clearError('valor');
            _onHoraChanged(v);
          },
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _obsCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Observações Clínicas / Escala (opcional)',
            hintText: 'Ex: Setor, intercorrências, aviso de escala...',
            helperText: 'Anotações gerais sobre o plantão',
          ),
        ),
        const SizedBox(height: 24),
        PlantaoSalvarButton(isSaving: isSaving, onPressed: _salvar),
        const SizedBox(height: 16),
      ],
    );
  }
}
