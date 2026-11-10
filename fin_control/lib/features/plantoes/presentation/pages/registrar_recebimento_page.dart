import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/validation/zod.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart'
    show CalcularStatusRecebimentoUseCase, ResultadoCalculoStatus;
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_info_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_form_fields.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_feedback_widgets.dart';

final _recebimentoSchema = z.object({
  'valor': z.number().positive(
    'Informe um valor recebido válido maior que zero',
  ),
});

class RegistrarRecebimentoPage extends ConsumerStatefulWidget {
  final Servico servico;
  const RegistrarRecebimentoPage({super.key, required this.servico});

  @override
  ConsumerState<RegistrarRecebimentoPage> createState() =>
      _RegistrarRecebimentoPageState();
}

class _RegistrarRecebimentoPageState
    extends ConsumerState<RegistrarRecebimentoPage> {
  static const _calcular = CalcularStatusRecebimentoUseCase();
  final _valorCtrl = TextEditingController();
  final _glosaCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  final _nfCtrl = TextEditingController();
  ResultadoCalculoStatus? _previewStatus;
  DateTime? _mesCompetencia;
  String? _erroValor;

  @override
  void dispose() {
    _valorCtrl.dispose();
    _glosaCtrl.dispose();
    _obsCtrl.dispose();
    _nfCtrl.dispose();
    super.dispose();
  }

  void _recalcular() {
    if (_erroValor != null) _erroValor = null;
    final valor = parseMoeda(_valorCtrl.text);
    final glosa = parseMoeda(_glosaCtrl.text);
    if (valor <= 0 && glosa <= 0) {
      setState(() => _previewStatus = null);
      return;
    }
    setState(() {
      _previewStatus = _calcular(
        servico: widget.servico,
        valorRecebido: valor,
        glosa: glosa,
      );
    });
  }

  void _confirmarRecebimento() {
    final valor = parseMoeda(_valorCtrl.text);
    final validation = _recebimentoSchema.safeParse({'valor': valor});
    if (!validation.isValid) {
      setState(() => _erroValor = validation.errors['valor']);
      return;
    }
    ref
        .read(confirmarRecebimentoProvider.notifier)
        .confirmar(
          servico: widget.servico,
          valorRecebido: valor,
          glosa: parseMoeda(_glosaCtrl.text),
          observacoes: _obsCtrl.text.trim().isEmpty
              ? null
              : _obsCtrl.text.trim(),
          notaFiscal: _nfCtrl.text.trim().isEmpty ? null : _nfCtrl.text.trim(),
          mesCompetencia: _mesCompetencia,
        );
  }

  void _aoConcluir(StatusServico? status) {
    final (msg, bg, textColor) = switch (status) {
      StatusServico.pago => (
        'Pagamento correto ✓',
        AppColors.pagoBg,
        AppColors.pagoText,
      ),
      StatusServico.pagoParcial => (
        'Divergência registrada — verifique glosa',
        AppColors.pagoParcialBg,
        AppColors.pagoParcialText,
      ),
      _ => (
        'Recebimento registrado',
        AppColors.surfaceContainerHigh,
        AppColors.onSurface,
      ),
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: bg,
        content: Text(msg, style: TextStyle(color: textColor)),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(confirmarRecebimentoProvider).isLoading;
    ref.listen(confirmarRecebimentoProvider, (prev, next) {
      if (next is AsyncError) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagemAmigavel(next.error!))));
      } else if (prev is AsyncLoading && next is AsyncData) {
        _aoConcluir(next.value);
      }
    });
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
        title: Text(
          'Registrar Recebimento',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecebimentoInfoCard(servico: widget.servico),
              const SizedBox(height: 24),
              Text(
                'Lançar Recebimento',
                style: AppTypography.title.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              CampoValorWidget(
                controller: _valorCtrl,
                label: 'Valor Real Recebido',
                hint: '0,00',
                helperText: 'Valor líquido efetivamente creditado na conta',
                errorText: _erroValor,
                onChanged: (_) => _recalcular(),
              ),
              const SizedBox(height: 12),
              CampoValorWidget(
                controller: _glosaCtrl,
                label: 'Glosa / Desconto Retido',
                hint: '0,00',
                helperText:
                    'Valor retido ou glosado pelo hospital/convênio (se houver)',
                onChanged: (_) => _recalcular(),
              ),
              const SizedBox(height: 12),
              NfTextField(controller: _nfCtrl),
              const SizedBox(height: 12),
              MesCompetenciaPicker(
                mesCompetencia: _mesCompetencia,
                onSelected: (d) => setState(() => _mesCompetencia = d),
              ),
              const SizedBox(height: 12),
              ObsTextField(controller: _obsCtrl),
              const SizedBox(height: 16),
              _buildFeedbackPreview(),
              const SizedBox(height: 24),
              BotaoConfirmarWidget(
                isSaving: isSaving,
                onPressed: _confirmarRecebimento,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackPreview() {
    final status = _previewStatus;
    if (status == null) return const SizedBox.shrink();
    return RecebimentoFeedbackCard(status: status);
  }
}
