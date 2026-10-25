import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/financeiro_sync_bridge.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/confirmar_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart'
    show CalcularStatusRecebimentoUseCase, ResultadoCalculoStatus;
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_form_fields.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_feedback_widgets.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_info_card.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';

final _recebimentoSchema = z.object({
  'valor': z.number().positive('Informe um valor recebido válido maior que zero'),
});

class RegistrarRecebimentoSheet extends ConsumerStatefulWidget {
  final Servico servico;
  final VoidCallback onConfirmado;
  const RegistrarRecebimentoSheet({
    super.key,
    required this.servico,
    required this.onConfirmado,
  });

  @override
  ConsumerState<RegistrarRecebimentoSheet> createState() =>
      _RegistrarRecebimentoSheetState();
}

class _RegistrarRecebimentoSheetState
    extends ConsumerState<RegistrarRecebimentoSheet> {
  final _valorCtrl = TextEditingController();
  final _glosaCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  final _nfCtrl = TextEditingController();
  final _confirmarRecebimento = getIt<ConfirmarRecebimentoUseCase>();
  static const _calcularStatus = CalcularStatusRecebimentoUseCase();
  bool _isSaving = false;
  ResultadoCalculoStatus? _previewStatus;
  DateTime? _mesCompetencia;
  Map<String, String> _errors = {};

  @override
  void dispose() {
    _valorCtrl.dispose();
    _glosaCtrl.dispose();
    _obsCtrl.dispose();
    _nfCtrl.dispose();
    super.dispose();
  }

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() {
        _errors = Map.from(_errors)..remove(field);
      });
    }
  }

  void _recalcularPreview() {
    _clearError('valor');
    final valor = parseMoeda(_valorCtrl.text);
    final glosa = parseMoeda(_glosaCtrl.text);
    if (valor <= 0 && glosa <= 0) {
      setState(() => _previewStatus = null);
      return;
    }
    setState(() {
      _previewStatus = _calcularStatus(
        servico: widget.servico,
        valorRecebido: valor,
        glosa: glosa,
      );
    });
  }

  Future<void> _confirmar() async {
    final valor = parseMoeda(_valorCtrl.text);
    final validation = _recebimentoSchema.safeParse({'valor': valor});

    if (!validation.isValid) {
      setState(() {
        _errors = validation.errors;
      });
      final firstMsg = validation.errors.values.first;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(firstMsg)),
      );
      return;
    }

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final novoStatus = await _confirmarRecebimento(
        servico: widget.servico,
        valorRecebido: valor,
        glosa: parseMoeda(_glosaCtrl.text),
        observacoes: _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
        notaFiscal: _nfCtrl.text.trim().isEmpty ? null : _nfCtrl.text.trim(),
        mesCompetencia: _mesCompetencia,
      );
      final (bg, msg) = novoStatus == StatusServico.pagoParcial
          ? (
              AppColors.pagoParcialBg,
              'Pagamento parcial registrado — verifique glosa',
            )
          : (AppColors.pagoBg, 'Recebimento confirmado ✓');

      notificarMutacaoFinanceira(ref);
      widget.onConfirmado();

      if (mounted) {
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
            backgroundColor: bg,
            content: Text(
              msg,
              style: const TextStyle(color: AppColors.onSecondaryContainer),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível confirmar o recebimento. Tente novamente.',
            ),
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
        RecebimentoInfoCard(servico: widget.servico),
        const SizedBox(height: 20),
        CampoValorWidget(
          controller: _valorCtrl,
          label: 'Valor Real Recebido (R\$)',
          hint: '0,00',
          helperText: 'Valor líquido efetivamente creditado na conta',
          errorText: _errors['valor'],
          onChanged: (_) => _recalcularPreview(),
        ),
        const SizedBox(height: 12),
        CampoValorWidget(
          controller: _glosaCtrl,
          label: 'Glosa / Desconto Retido (R\$)',
          hint: '0,00',
          helperText: 'Valor retido ou glosado pelo hospital/convênio',
          onChanged: (_) => _recalcularPreview(),
        ),
        const SizedBox(height: 12),
        NfTextField(controller: _nfCtrl),
        const SizedBox(height: 12),
        MesCompetenciaPicker(
          mesCompetencia: _mesCompetencia,
          onSelected: (data) => setState(() => _mesCompetencia = data),
        ),
        const SizedBox(height: 12),
        ObsTextField(controller: _obsCtrl),
        const SizedBox(height: 16),
        if (_previewStatus != null)
          RecebimentoFeedbackCard(status: _previewStatus!),
        const SizedBox(height: 20),
        BotaoConfirmarWidget(
          isSaving: _isSaving,
          onPressed: _confirmar,
        ),
      ],
    );
  }
}
