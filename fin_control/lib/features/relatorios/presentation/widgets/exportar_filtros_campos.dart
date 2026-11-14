import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:flutter/material.dart';

/// Campos puros da folha de exportação (Stitch "Filtros de Exportação").

/// Título de seção em maiúsculas, com o conteúdo abaixo.
class SecaoFiltro extends StatelessWidget {
  final String titulo;
  final Widget child;

  const SecaoFiltro({super.key, required this.titulo, required this.child});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        titulo.toUpperCase(),
        style: AppTypography.label.copyWith(
          color: AppColors.onSurfaceVariant,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 10),
      child,
    ],
  );
}

/// Mês com setas `<` `>` (mesmo padrão do seletor de Relatórios). Seta sem
/// callback fica desabilitada: é assim que "até antes de de" é bloqueado.
class SeletorMesCampo extends StatelessWidget {
  final String rotulo;
  final String mes;
  final VoidCallback? onAnterior;
  final VoidCallback? onProximo;

  const SeletorMesCampo({
    super.key,
    required this.rotulo,
    required this.mes,
    this.onAnterior,
    this.onProximo,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        rotulo,
        style: AppTypography.labelSm.copyWith(
          color: AppColors.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 4),
      Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: '$rotulo: mês anterior',
              visualDensity: VisualDensity.compact,
              onPressed: onAnterior,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                mes,
                textAlign: TextAlign.center,
                style: AppTypography.title,
              ),
            ),
            IconButton(
              tooltip: '$rotulo: próximo mês',
              visualDensity: VisualDensity.compact,
              onPressed: onProximo,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Controle segmentado tonal: fundo cinza, opção escolhida em branco.
class SegmentadoTonal<T> extends StatelessWidget {
  final Map<T, String> opcoes;
  final T selecionado;
  final ValueChanged<T> onChanged;

  const SegmentadoTonal({
    super.key,
    required this.opcoes,
    required this.selecionado,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        for (final MapEntry(key: valor, value: rotulo) in opcoes.entries)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(valor),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: valor == selecionado
                      ? AppColors.surfaceContainerLowest
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    rotulo,
                    style: AppTypography.label.copyWith(
                      color: valor == selecionado
                          ? AppColors.primary
                          : AppColors.onSurfaceVariant,
                      fontWeight: valor == selecionado
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Chips de seleção múltipla com "Todos" na frente. `selecionados` vazio =
/// todos.
class ChipsSelecao extends StatelessWidget {
  final List<(String id, String nome)> opcoes;
  final Set<String> selecionados;
  final VoidCallback onTodos;
  final ValueChanged<String> onAlternar;

  const ChipsSelecao({
    super.key,
    required this.opcoes,
    required this.selecionados,
    required this.onTodos,
    required this.onAlternar,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      _chip('Todos', selecionados.isEmpty, onTodos),
      for (final (id, nome) in opcoes)
        _chip(nome, selecionados.contains(id), () => onAlternar(id)),
    ],
  );

  Widget _chip(String rotulo, bool ativo, VoidCallback onTap) => ChoiceChip(
    label: Text(
      rotulo,
      style: AppTypography.label.copyWith(
        color: ativo ? AppColors.onPrimary : AppColors.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    ),
    selected: ativo,
    showCheckmark: false,
    onSelected: (_) => onTap(),
    selectedColor: AppColors.primary,
    backgroundColor: AppColors.surfaceContainerHigh,
    side: BorderSide.none,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  );
}

/// Dois cartões de formato (Excel / CSV), sem borda: o escolhido ganha fundo
/// azul claro e check.
class FormatoOpcoes<T> extends StatelessWidget {
  final List<(T valor, String titulo, String detalhe, IconData icone)> opcoes;
  final T selecionado;
  final ValueChanged<T> onChanged;

  const FormatoOpcoes({
    super.key,
    required this.opcoes,
    required this.selecionado,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, (valor, titulo, detalhe, icone)) in opcoes.indexed) ...[
        if (i > 0) const SizedBox(width: 12),
        Expanded(child: _cartao(valor, titulo, detalhe, icone)),
      ],
    ],
  );

  Widget _cartao(T valor, String titulo, String detalhe, IconData icone) {
    final ativo = valor == selecionado;
    return Material(
      color: ativo
          ? AppColors.primary.withValues(alpha: 0.08)
          : AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onChanged(valor),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icone,
                    color: ativo
                        ? AppColors.primary
                        : AppColors.onSurfaceVariant,
                  ),
                  const Spacer(),
                  if (ativo)
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.primary,
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(titulo, style: AppTypography.title),
              const SizedBox(height: 2),
              Text(
                detalhe,
                style: AppTypography.labelSm.copyWith(
                  color: ativo ? AppColors.primary : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
