import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/confirmar_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart'
    show CalcularStatusRecebimentoUseCase, ResultadoCalculoStatus;
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_form_fields.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_feedback_widgets.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_info_card.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';

class RegistrarRecebimentoSheet extends StatefulWidget {
  final Servico servico;
  final VoidCallback onConfirmado;
  const RegistrarRecebimentoSheet({
    super.key,
    required this.servico,
    required this.onConfirmado,
  });

  @override
  State<RegistrarRecebimentoSheet> createState() =>
      _RegistrarRecebimentoSheetState();
}

class _RegistrarRecebimentoSheetState extends State<RegistrarRecebimentoSheet> {
  final _valorCtrl = TextEditingController();
  final _glosaCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  final _nfCtrl = TextEditingController();
  final _confirmarRecebimento = getIt<ConfirmarRecebimentoUseCase>();
  static const _calcularStatus = CalcularStatusRecebimentoUseCase();
  bool _isSaving = false;
  ResultadoCalculoStatus? _previewStatus;
  DateTime? _mesCompetencia;

  @override
  void dispose() {
    _valorCtrl.dispose();
    _glosaCtrl.dispose();
    _obsCtrl.dispose();
    _nfCtrl.dispose();
    super.dispose();
  }

  void _recalcularPreview() {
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
    if (valor <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe um valor válido')));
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Registrar Recebimento',
            style: AppTypography.headlineSm.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          RecebimentoInfoCard(servico: widget.servico),
          const SizedBox(height: 24),
          CampoValorWidget(
            controller: _valorCtrl,
            label: 'Valor Real Recebido',
            onChanged: (_) => _recalcularPreview(),
          ),
          const SizedBox(height: 16),
          _buildComparacaoSection(),
          const SizedBox(height: 16),
          CampoValorWidget(
            controller: _glosaCtrl,
            label: 'Glosa / Desconto Retido',
            hint: '0,00',
            onChanged: (_) => _recalcularPreview(),
          ),
          const SizedBox(height: 16),
          NfTextField(controller: _nfCtrl),
          const SizedBox(height: 16),
          MesCompetenciaPicker(
            mesCompetencia: _mesCompetencia,
            onSelected: (d) => setState(() => _mesCompetencia = d),
          ),
          const SizedBox(height: 16),
          ObsTextField(controller: _obsCtrl, label: 'Observações do pagamento'),
          const SizedBox(height: 24),
          BotaoConfirmarWidget(
            isSaving: _isSaving,
            onPressed: _confirmar,
            label: 'Confirmar Recebimento',
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildComparacaoSection() {
    if (_previewStatus == null) return const SizedBox.shrink();
    if (_previewStatus!.status == StatusServico.pago) {
      return const FeedbackCorretoWidget();
    }
    final diferenca =
        widget.servico.valorLiquidoPrevisto -
        parseMoeda(_glosaCtrl.text) -
        parseMoeda(_valorCtrl.text);
    return FeedbackDivergenteWidget(diferenca: diferenca);
  }
}
