import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';

class DefinirMetaSheet extends StatefulWidget {
  final double? valorMetaAtual;
  final int? percentualAlertaAtual;
  final Future<void> Function(double valorMeta, int percentualAlerta) onSalvar;

  const DefinirMetaSheet({
    super.key,
    this.valorMetaAtual,
    this.percentualAlertaAtual,
    required this.onSalvar,
  });

  @override
  State<DefinirMetaSheet> createState() => _DefinirMetaSheetState();
}

class _DefinirMetaSheetState extends State<DefinirMetaSheet> {
  late final TextEditingController _valorCtrl;
  late double _percentualAlerta;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _valorCtrl = TextEditingController(
      text: widget.valorMetaAtual?.toStringAsFixed(2) ?? '',
    );
    _percentualAlerta = (widget.percentualAlertaAtual ?? 80).toDouble();
  }

  @override
  void dispose() {
    _valorCtrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final valor = parseMoeda(_valorCtrl.text);
    if (valor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um valor de meta válido')),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      await widget.onSalvar(valor, _percentualAlerta.round());
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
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
            'Meta de Economia',
            style: AppTypography.headlineSm.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ClinicalTextField(
            controller: _valorCtrl,
            hintText: 'Valor da meta (R\$)',
            icon: Icons.savings_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 20),
          Text(
            'Alerta ao atingir ${_percentualAlerta.round()}%',
            style: AppTypography.label.copyWith(color: AppColors.onSurface),
          ),
          Slider(
            value: _percentualAlerta,
            min: 70,
            max: 90,
            divisions: 4,
            activeColor: AppColors.primary,
            label: '${_percentualAlerta.round()}%',
            onChanged: (v) => setState(() => _percentualAlerta = v),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _salvar,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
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
                  : const Text('Salvar Meta'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
