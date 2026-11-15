import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Uma linha da planilha na revisão: número da linha, data, local, valor,
/// situação e, embaixo, os erros e avisos. Duplicadas têm caixa de seleção
/// (RF-04).
class LinhaImportacaoItem extends StatelessWidget {
  final LinhaImportacao linha;
  final bool incluida;
  final ValueChanged<int>? onAlternar;

  const LinhaImportacaoItem({
    super.key,
    required this.linha,
    this.incluida = false,
    this.onAlternar,
  });

  static final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
  static final _data = DateFormat('dd/MM/yyyy', 'pt_BR');

  bool get _duplicada => linha.situacao == SituacaoLinha.duplicada;

  @override
  Widget build(BuildContext context) {
    final conteudo = Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_duplicada)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Checkbox(
                value: incluida,
                onChanged: onAlternar == null
                    ? null
                    : (_) => onAlternar!(linha.numero),
                visualDensity: VisualDensity.compact,
              ),
            ),
          Expanded(child: _detalhes()),
        ],
      ),
    );

    return Semantics(
      label: 'Linha ${linha.numero}, ${_rotulo.$1}',
      child: _duplicada && onAlternar != null
          ? InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onAlternar!(linha.numero),
              child: conteudo,
            )
          : conteudo,
    );
  }

  Widget _detalhes() {
    final valor = linha.valorEsperado;
    final cinza = AppTypography.bodySm.copyWith(
      color: AppColors.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Flexível: com fonte grande, corta a data em vez de empurrar
            // o badge para fora da tela.
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Linha ${linha.numero}',
                  style: AppTypography.labelSm,
                  children: [
                    if (linha.data != null)
                      TextSpan(
                        text: '   ${_data.format(linha.data!)}',
                        style: cinza,
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            _Badge(texto: _rotulo.$1, fundo: _rotulo.$2, cor: _rotulo.$3),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                linha.servico.isEmpty ? 'Sem serviço' : linha.servico,
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (valor != null) ...[
              const SizedBox(width: 8),
              Text(
                _moeda.format(valor),
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
        if (linha.cancelado) Text('Entra como cancelado', style: cinza),
        if (_duplicada)
          Text(
            incluida
                ? 'Vai entrar mesmo sendo duplicada'
                : 'Mesmo local, dia e turno de um plantão do app ou de outra linha',
            style: cinza,
          ),
        for (final erro in linha.erros)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              erro,
              style: AppTypography.bodySm.copyWith(color: AppColors.error),
            ),
          ),
        for (final aviso in linha.avisos)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(aviso, style: cinza),
          ),
      ],
    );
  }

  (String, Color, Color) get _rotulo => switch (linha.situacao) {
    SituacaoLinha.nova => ('Nova', AppColors.pagoBg, AppColors.pagoText),
    SituacaoLinha.duplicada => (
      'Duplicada',
      AppColors.pendenteBg,
      AppColors.pendenteText,
    ),
    SituacaoLinha.erro => (
      'Erro',
      AppColors.divergenteBg,
      AppColors.divergenteText,
    ),
  };
}

class _Badge extends StatelessWidget {
  final String texto;
  final Color fundo;
  final Color cor;

  const _Badge({required this.texto, required this.fundo, required this.cor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: ShapeDecoration(color: fundo, shape: const StadiumBorder()),
      child: Text(
        texto,
        style: AppTypography.labelSm.copyWith(
          color: cor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
