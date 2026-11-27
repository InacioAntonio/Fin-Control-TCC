import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:flutter/material.dart';

/// Calendário de mês e ano: ano no topo e os 12 meses em grade. Tocar num mês
/// fecha e devolve o dia 1 dele; fechar sem escolher devolve `null`.
/// [primeiroMes] e [ultimoMes] (dia 1, inclusive) limitam o que pode ser tocado.
Future<DateTime?> mostrarSeletorMes(
  BuildContext context, {
  required String titulo,
  required DateTime selecionado,
  DateTime? primeiroMes,
  DateTime? ultimoMes,
}) => showDialog<DateTime>(
  context: context,
  builder: (_) => SeletorMesDialog(
    titulo: titulo,
    selecionado: selecionado,
    primeiroMes: primeiroMes,
    ultimoMes: ultimoMes,
  ),
);

class SeletorMesDialog extends StatefulWidget {
  final String titulo;
  final DateTime selecionado;
  final DateTime? primeiroMes;
  final DateTime? ultimoMes;

  const SeletorMesDialog({
    super.key,
    required this.titulo,
    required this.selecionado,
    this.primeiroMes,
    this.ultimoMes,
  });

  @override
  State<SeletorMesDialog> createState() => _SeletorMesDialogState();
}

class _SeletorMesDialogState extends State<SeletorMesDialog> {
  static const _colunas = 3;

  late int _ano = widget.selecionado.year;

  bool _permitido(DateTime mes) {
    final primeiro = widget.primeiroMes;
    final ultimo = widget.ultimoMes;
    return (primeiro == null || !mes.isBefore(primeiro)) &&
        (ultimo == null || !mes.isAfter(ultimo));
  }

  @override
  Widget build(BuildContext context) {
    final temAnoAnterior = _permitido(DateTime(_ano - 1, 12));
    final temProximoAno = _permitido(DateTime(_ano + 1));

    return Dialog(
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.titulo, style: AppTypography.titleLg),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Ano anterior',
                    onPressed: temAnoAnterior
                        ? () => setState(() => _ano--)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '$_ano',
                      textAlign: TextAlign.center,
                      style: AppTypography.headlineXs,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Próximo ano',
                    onPressed: temProximoAno
                        ? () => setState(() => _ano++)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (var inicio = 1; inicio <= 12; inicio += _colunas) ...[
                if (inicio > 1) const SizedBox(height: 8),
                Row(
                  children: [
                    for (var m = inicio; m < inicio + _colunas; m++) ...[
                      if (m > inicio) const SizedBox(width: 8),
                      Expanded(child: _mes(DateTime(_ano, m))),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mes(DateTime mes) => CelulaMes(
    rotulo: rotuloMesAbreviado(mes).split('/').first,
    selecionado:
        mes.year == widget.selecionado.year &&
        mes.month == widget.selecionado.month,
    onTap: _permitido(mes) ? () => Navigator.of(context).pop(mes) : null,
  );
}

/// Uma célula da grade. `onTap` nulo = mês fora do intervalo permitido.
class CelulaMes extends StatelessWidget {
  final String rotulo;
  final bool selecionado;
  final VoidCallback? onTap;

  const CelulaMes({
    super.key,
    required this.rotulo,
    required this.selecionado,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final raio = BorderRadius.circular(12);
    return Semantics(
      button: true,
      selected: selecionado,
      enabled: onTap != null,
      child: Material(
        color: selecionado ? AppColors.primary : AppColors.surfaceContainerLow,
        borderRadius: raio,
        child: InkWell(
          borderRadius: raio,
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  rotulo,
                  style: AppTypography.title.copyWith(
                    color: selecionado
                        ? AppColors.onPrimary
                        : onTap == null
                        ? AppColors.onSurface.withValues(alpha: 0.32)
                        : AppColors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
