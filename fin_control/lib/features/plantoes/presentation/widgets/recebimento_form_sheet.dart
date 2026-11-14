import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_form_fields.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';

/// Formulário de um pagamento (novo ou edição). Casca Consumer (LEI 1); o
/// carregamento e o erro vêm do [recebimentoAcoesProvider] (LEI 3).
class RecebimentoFormSheet extends ConsumerStatefulWidget {
  final Servico servico;

  /// Preenchido na edição; null para um pagamento novo.
  final Recebimento? existente;

  const RecebimentoFormSheet({
    super.key,
    required this.servico,
    this.existente,
  });

  @override
  ConsumerState<RecebimentoFormSheet> createState() =>
      _RecebimentoFormSheetState();
}

class _RecebimentoFormSheetState extends ConsumerState<RecebimentoFormSheet> {
  late final TextEditingController _valorCtrl;
  late final TextEditingController _glosaCtrl;
  late final TextEditingController _motivoCtrl;
  late final TextEditingController _nfCtrl;
  late final TextEditingController _obsCtrl;
  late SituacaoGlosa? _situacao;
  late DateTime _dataPagamento;
  late DateTime _competencia;
  Map<String, String> _erros = const {};

  @override
  void initState() {
    super.initState();
    final e = widget.existente;
    _valorCtrl = TextEditingController(text: _texto(e?.valorRecebido));
    _glosaCtrl = TextEditingController(text: _texto(e?.valorGlosa));
    _motivoCtrl = TextEditingController(text: e?.motivoGlosa ?? '');
    _nfCtrl = TextEditingController(text: e?.notaFiscal ?? '');
    _obsCtrl = TextEditingController(text: e?.observacoes ?? '');
    _situacao = e?.situacaoGlosa;
    _dataPagamento = e?.dataPagamento ?? DateTime.now();
    _competencia = e?.competencia ?? widget.servico.mesReferencia;
  }

  @override
  void dispose() {
    _valorCtrl.dispose();
    _glosaCtrl.dispose();
    _motivoCtrl.dispose();
    _nfCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  static String _texto(double? v) =>
      (v == null || v <= 0) ? '' : v.toStringAsFixed(2).replaceAll('.', ',');

  static String? _nulo(String s) => s.trim().isEmpty ? null : s.trim();

  void _confirmar() {
    final valor = parseMoeda(_valorCtrl.text);
    final glosa = parseMoeda(_glosaCtrl.text);
    final situacao = glosa > 0 ? _situacao : null;

    final erros = validarRecebimento(
      valorRecebido: valor,
      valorGlosa: glosa,
      situacaoGlosa: situacao,
      motivoGlosa: _motivoCtrl.text,
    );
    if (erros.isNotEmpty) {
      setState(() => _erros = erros);
      return;
    }
    setState(() => _erros = const {});

    final acoes = ref.read(recebimentoAcoesProvider.notifier);
    final motivo = situacao == SituacaoGlosa.contestada
        ? _nulo(_motivoCtrl.text)
        : null;
    final existente = widget.existente;

    if (existente == null) {
      unawaited(
        acoes.registrar(
          servico: widget.servico,
          valorRecebido: valor,
          valorGlosa: glosa,
          situacaoGlosa: situacao,
          motivoGlosa: motivo,
          dataPagamento: _dataPagamento,
          competencia: _competencia,
          notaFiscal: _nulo(_nfCtrl.text),
          observacoes: _nulo(_obsCtrl.text),
        ),
      );
    } else {
      unawaited(
        acoes.editar(
          Recebimento(
            id: existente.id,
            servicoId: existente.servicoId,
            valorRecebido: valor,
            valorGlosa: glosa,
            situacaoGlosa: situacao,
            motivoGlosa: motivo,
            dataPagamento: _dataPagamento,
            competencia: _competencia,
            notaFiscal: _nulo(_nfCtrl.text),
            observacoes: _nulo(_obsCtrl.text),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final salvando = ref.watch(recebimentoAcoesProvider).isLoading;
    ref.listen(recebimentoAcoesProvider, (prev, next) {
      final erro = next.error;
      if (next.hasError && erro != null) {
        ScaffoldMessenger.of(context).mostrarErro(mensagemAmigavel(erro));
      } else if (prev is AsyncLoading && next is AsyncData) {
        Navigator.of(context).pop();
      }
    });

    final temGlosa = parseMoeda(_glosaCtrl.text) > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CampoValorWidget(
          controller: _valorCtrl,
          label: 'Valor recebido',
          hint: '0,00',
          helperText: 'Valor efetivamente creditado na conta',
          errorText: _erros['valor'],
          onChanged: (_) => setState(() => _erros = const {}),
        ),
        const SizedBox(height: 12),
        CampoValorWidget(
          controller: _glosaCtrl,
          label: 'Glosa / valor retido (opcional)',
          hint: '0,00',
          helperText: 'Valor retido pelo hospital que não foi pago',
          errorText: _erros['glosa'],
          onChanged: (_) => setState(() => _erros = const {}),
        ),
        if (temGlosa) ...[
          const SizedBox(height: 12),
          SegmentedButton<SituacaoGlosa>(
            emptySelectionAllowed: true,
            segments: const [
              ButtonSegment(
                value: SituacaoGlosa.reconhecida,
                label: Text('Reconheço'),
              ),
              ButtonSegment(
                value: SituacaoGlosa.contestada,
                label: Text('Vou contestar'),
              ),
            ],
            selected: {?_situacao},
            onSelectionChanged: (s) => setState(() {
              _situacao = s.isEmpty ? null : s.first;
              _erros = const {};
            }),
          ),
          if (_erros['situacao'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _erros['situacao']!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ),
          if (_situacao == SituacaoGlosa.contestada) ...[
            const SizedBox(height: 12),
            ObsTextField(
              controller: _motivoCtrl,
              label: 'Motivo da contestação',
              errorText: _erros['motivo'],
            ),
          ],
        ],
        const SizedBox(height: 12),
        DataPagamentoPicker(
          data: _dataPagamento,
          onSelected: (d) => setState(() => _dataPagamento = d),
        ),
        const SizedBox(height: 12),
        MesCompetenciaPicker(
          mesCompetencia: _competencia,
          onSelected: (d) => setState(() => _competencia = d),
        ),
        const SizedBox(height: 12),
        NfTextField(controller: _nfCtrl),
        const SizedBox(height: 12),
        ObsTextField(controller: _obsCtrl),
        const SizedBox(height: 20),
        BotaoConfirmarWidget(
          isSaving: salvando,
          onPressed: _confirmar,
          label: widget.existente == null
              ? 'Registrar pagamento'
              : 'Salvar alterações',
        ),
      ],
    );
  }
}
