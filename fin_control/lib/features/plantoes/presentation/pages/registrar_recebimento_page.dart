import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/confirmar_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/extensions/status_servico_extension.dart';
import 'package:intl/intl.dart';

class RegistrarRecebimentoPage extends StatefulWidget {
  final Servico servico;

  const RegistrarRecebimentoPage({super.key, required this.servico});

  @override
  State<RegistrarRecebimentoPage> createState() =>
      _RegistrarRecebimentoPageState();
}

class _RegistrarRecebimentoPageState extends State<RegistrarRecebimentoPage> {
  final _confirmar = getIt<ConfirmarRecebimentoUseCase>();
  final _calcular = CalcularStatusRecebimentoUseCase();
  final _valorCtrl = TextEditingController();
  final _glosaCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();

  bool _isSaving = false;
  StatusServico? _previewStatus;

  final _fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  final _dateFmt = DateFormat('dd/MM/yyyy');

  @override
  void dispose() {
    _valorCtrl.dispose();
    _glosaCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  double _parseMoeda(String texto) {
    if (texto.isEmpty) return 0;
    // Remove símbolo de moeda e espaços
    final limpo = texto.replaceAll(RegExp(r'[R$\s]'), '');
    // Detecta formato brasileiro (vírgula como decimal)
    final temVirgulaDecimal = RegExp(
      r'^\d{1,3}(\.\d{3})*,\d{2}$',
    ).hasMatch(limpo);
    if (temVirgulaDecimal) {
      return double.tryParse(limpo.replaceAll('.', '').replaceAll(',', '.')) ??
          0;
    }
    return double.tryParse(limpo.replaceAll(',', '')) ?? 0;
  }

  void _recalcular() {
    final valor = _parseMoeda(_valorCtrl.text);
    final glosa = _parseMoeda(_glosaCtrl.text);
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

  Future<void> _confirmarRecebimento() async {
    final valor = _parseMoeda(_valorCtrl.text);
    if (valor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o valor real recebido')),
      );
      return;
    }

    final glosa = _parseMoeda(_glosaCtrl.text);
    final obs = _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim();

    setState(() => _isSaving = true);

    try {
      final status = await _confirmar(
        servico: widget.servico,
        valorRecebido: valor,
        glosa: glosa,
        observacoes: obs,
      );

      if (!mounted) return;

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
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBlocoSomenteLeitura(),
              const SizedBox(height: 24),
              _buildBlocoEditavel(),
              const SizedBox(height: 16),
              _buildFeedbackPreview(),
              const SizedBox(height: 24),
              _buildBotaoConfirmar(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppColors.onSurface),
      title: Text(
        'Registrar Recebimento',
        style: AppTypography.headline.copyWith(fontSize: 20),
      ),
    );
  }

  Widget _buildBlocoSomenteLeitura() {
    final s = widget.servico;
    final desconto = s.percentualDesconto > 0
        ? _fmt.format(s.valorBrutoPrevisto - s.valorLiquidoPrevisto)
        : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_hospital_outlined,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.tipo.nome,
                  style: AppTypography.title,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (s.tipo.local != null) ...[
            const SizedBox(height: 4),
            Text(
              s.tipo.local!,
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
          if (s.tipoPlantao != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                s.tipoPlantao!.label,
                style: AppTypography.label.copyWith(
                  color: AppColors.primary,
                  fontSize: 11,
                ),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          _linha('Data', _dateFmt.format(s.data)),
          const SizedBox(height: 8),
          _linha(
            'Horas',
            '${s.quantidade.toStringAsFixed(0)}h × ${_fmt.format(s.valorHora)}/h',
          ),
          const SizedBox(height: 8),
          _linha('Valor Bruto', _fmt.format(s.valorBrutoPrevisto)),
          if (desconto != null) ...[
            const SizedBox(height: 8),
            _linha(
              'Desconto (${s.percentualDesconto}%)',
              '− $desconto',
              destaque: false,
              cor: AppColors.error,
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          _linha(
            'Valor Líquido Esperado',
            _fmt.format(s.valorLiquidoPrevisto),
            destaque: true,
          ),
        ],
      ),
    );
  }

  Widget _linha(
    String label,
    String valor, {
    bool destaque = false,
    Color? cor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        Text(
          valor,
          style: destaque
              ? AppTypography.title.copyWith(
                  color: AppColors.primary,
                  fontSize: 16,
                )
              : AppTypography.title.copyWith(color: cor ?? AppColors.onSurface),
        ),
      ],
    );
  }

  Widget _buildBlocoEditavel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Lançar Recebimento',
          style: AppTypography.title.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _buildCampoValor(
          controller: _valorCtrl,
          label: 'Valor Real Recebido',
          onChanged: (_) => _recalcular(),
        ),
        const SizedBox(height: 12),
        _buildCampoValor(
          controller: _glosaCtrl,
          label: 'Glosa / Desconto Retido',
          hint: '0,00',
          onChanged: (_) => _recalcular(),
        ),
        const SizedBox(height: 12),
        TextField(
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
        ),
      ],
    );
  }

  Widget _buildCampoValor({
    required TextEditingController controller,
    required String label,
    String? hint,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      style: AppTypography.headlineSm,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: 'R\$ ',
        prefixStyle: AppTypography.body.copyWith(
          color: AppColors.onSurfaceVariant,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }

  Widget _buildFeedbackPreview() {
    if (_previewStatus == null) return const SizedBox.shrink();

    final isPago = _previewStatus == StatusServico.pago;
    final bg = _previewStatus!.bgColor;
    final textColor = _previewStatus!.textColor;
    final icon = isPago ? Icons.check_circle : Icons.warning_amber_rounded;

    String msg;
    if (isPago) {
      msg = 'Valor correto — sem divergências';
    } else {
      final valor = _parseMoeda(_valorCtrl.text);
      final glosa = _parseMoeda(_glosaCtrl.text);
      final dif = widget.servico.valorLiquidoPrevisto - glosa - valor;
      msg = 'Divergência de ${_fmt.format(dif.abs())}';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              msg,
              style: AppTypography.title.copyWith(color: textColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBotaoConfirmar() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _confirmarRecebimento,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isSaving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: AppColors.onPrimary,
                  strokeWidth: 2,
                ),
              )
            : Text(
                'Confirmar Recebimento',
                style: AppTypography.title.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
