import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/confirmar_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart'
    show CalcularStatusRecebimentoUseCase, ResultadoCalculoStatus;
import 'package:intl/intl.dart';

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
  final _confirmarRecebimento = getIt<ConfirmarRecebimentoUseCase>();
  final _calcularStatus = CalcularStatusRecebimentoUseCase();

  bool _isSaving = false;
  ResultadoCalculoStatus? _previewStatus;

  final _currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void dispose() {
    _valorCtrl.dispose();
    _glosaCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  void _onValorChanged(String _) => _recalcularPreview();
  void _onGlosaChanged(String _) => _recalcularPreview();

  double _parseMoeda(String texto) {
    final normalizado = texto.replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(normalizado) ?? 0;
  }

  void _recalcularPreview() {
    final valor = _parseMoeda(_valorCtrl.text);
    final glosa = _parseMoeda(_glosaCtrl.text);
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
    final valor = _parseMoeda(_valorCtrl.text);
    if (valor <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe um valor válido')));
      return;
    }

    setState(() => _isSaving = true);

    final glosa = _parseMoeda(_glosaCtrl.text);
    final observacoes = _obsCtrl.text.trim().isEmpty
        ? null
        : _obsCtrl.text.trim();

    try {
      final novoStatus = await _confirmarRecebimento(
        servico: widget.servico,
        valorRecebido: valor,
        glosa: glosa,
        observacoes: observacoes,
      );

      if (!mounted) return;

      if (novoStatus == StatusServico.pagoParcial) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.pagoParcialBg,
            content: Text(
              'Pagamento parcial registrado — verifique glosa',
              style: const TextStyle(color: AppColors.pagoParcialText),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.pagoBg,
            content: Text(
              'Recebimento confirmado ✓',
              style: TextStyle(color: AppColors.pagoText),
            ),
          ),
        );
      }

      widget.onConfirmado();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao confirmar: $e')));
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
          _buildHandle(),
          const SizedBox(height: 20),
          _buildTitle(),
          const SizedBox(height: 24),
          _buildDetalhesSection(),
          const SizedBox(height: 24),
          _buildValorInput(),
          const SizedBox(height: 16),
          _buildComparacaoSection(),
          const SizedBox(height: 16),
          _buildGlosaInput(),
          const SizedBox(height: 16),
          _buildObsInput(),
          const SizedBox(height: 24),
          _buildConfirmarButton(),
          const SizedBox(height: 16),
        ],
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
    return Text(
      'Registrar Recebimento',
      style: AppTypography.headlineSm.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildDetalhesSection() {
    final servico = widget.servico;
    final dataFormatada = DateFormat('dd/MM/yyyy').format(servico.data);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _detalheRow('Serviço', servico.tipo.nome),
          const SizedBox(height: 8),
          _detalheRow('Data', dataFormatada),
          const SizedBox(height: 8),
          _detalheRow('Horas', '${servico.quantidade.toStringAsFixed(0)}h'),
          const SizedBox(height: 8),
          _detalheRow('Valor/Hora', _currencyFormat.format(servico.valorHora)),
          if (servico.percentualDesconto > 0) ...[
            const SizedBox(height: 8),
            _detalheRow('Desconto', '${servico.percentualDesconto}%'),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),
          _detalheRow(
            'Valor Calculado',
            _currencyFormat.format(servico.valorEsperado),
            destaque: true,
          ),
        ],
      ),
    );
  }

  Widget _detalheRow(String label, String valor, {bool destaque = false}) {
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
              ? AppTypography.title.copyWith(color: AppColors.primary)
              : AppTypography.title,
        ),
      ],
    );
  }

  Widget _buildValorInput() {
    return TextField(
      controller: _valorCtrl,
      onChanged: _onValorChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      style: AppTypography.headlineSm,
      decoration: InputDecoration(
        labelText: 'Valor Real Recebido',
        prefixText: 'R\$ ',
        prefixStyle: AppTypography.headlineSm.copyWith(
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

  Widget _buildGlosaInput() {
    return TextField(
      controller: _glosaCtrl,
      onChanged: _onGlosaChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      style: AppTypography.title,
      decoration: InputDecoration(
        labelText: 'Glosa / Desconto Retido',
        prefixText: 'R\$ ',
        hintText: '0,00',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }

  Widget _buildObsInput() {
    return TextField(
      controller: _obsCtrl,
      maxLines: 2,
      decoration: InputDecoration(
        labelText: 'Observações do pagamento',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }

  Widget _buildComparacaoSection() {
    if (_previewStatus == null) return const SizedBox.shrink();
    if (_previewStatus == StatusServico.pago) return _buildFeedbackCorreto();

    final glosa = double.tryParse(_glosaCtrl.text.replaceAll(',', '.')) ?? 0;
    final valor = double.tryParse(_valorCtrl.text.replaceAll(',', '.')) ?? 0;
    final diferenca = widget.servico.valorLiquidoPrevisto - glosa - valor;
    return _buildFeedbackDivergente(diferenca);
  }

  Widget _buildFeedbackCorreto() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.pagoBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.pagoText, size: 20),
          const SizedBox(width: 12),
          Text(
            'Valor pago está correto ✓',
            style: AppTypography.title.copyWith(color: AppColors.pagoText),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackDivergente(double diferenca) {
    final sinal = diferenca > 0 ? '+' : '';
    final textoValor = '$sinal${_currencyFormat.format(diferenca)}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.divergenteBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.divergenteText,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Divergência detectada',
                  style: AppTypography.title.copyWith(
                    color: AppColors.divergenteText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Diferença: $textoValor',
                  style: AppTypography.body.copyWith(
                    color: AppColors.divergenteText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmarButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _confirmar,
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
