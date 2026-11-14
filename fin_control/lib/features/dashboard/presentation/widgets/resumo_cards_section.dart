import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';

/// Resumo do mês na Home, no estilo "prontuário": o saldo é a manchete, a
/// barra mostra quanto entrou e quanto saiu, e os outros valores ficam numa
/// única ficha (rótulo à esquerda, valor à direita), sem cards empilhados.
class ResumoCardsSection extends StatelessWidget {
  final ResumoFinanceiroEntity resumo;

  /// Mês a que o resumo se refere (os valores dizem o período, RULES.md R1).
  final DateTime mes;

  const ResumoCardsSection({
    super.key,
    required this.resumo,
    required this.mes,
  });

  static final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

  /// Algarismos de largura fixa: os valores alinham como num extrato.
  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final nomeMes = DateFormat('MMMM', 'pt_BR').format(mes);
    final mesAno = DateFormat("MMMM 'de' yyyy", 'pt_BR').format(mes);
    final qtdPlantoes = resumo.quantidadePlantoes;
    final qtdDespesas = resumo.quantidadeDespesas;
    final qtdPendentes = resumo.quantidadePendentes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Manchete(
          mesAno: mesAno,
          nomeMes: nomeMes,
          saldo: resumo.saldoMes,
          entrou: resumo.totalRecebidoMes,
          saiu: resumo.totalDespesasMes,
          maiorGasto: resumo.categoriaMaiorDespesa == null
              ? null
              : 'Maior gasto: ${resumo.categoriaMaiorDespesa}, '
                    '${_moeda.format(resumo.valorMaiorDespesa ?? 0)}',
        ),
        const SizedBox(height: 24),
        // Uma ficha só (camada de tom), linhas separadas por espaço.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _LinhaFicha(
                rotulo: 'A receber (todos os meses)',
                detalhe: qtdPendentes == 1
                    ? '1 plantão em aberto'
                    : '$qtdPendentes plantões em aberto',
                valor: _moeda.format(resumo.saldoPendente),
              ),
              _LinhaFicha(
                rotulo: 'Previsto em $nomeMes',
                detalhe:
                    '${qtdPlantoes == 1 ? '1 plantão' : '$qtdPlantoes plantões'}, '
                    '${_moeda.format(resumo.totalRecebidoMes)} já recebidos',
                valor: _moeda.format(resumo.totalPlantoesMes),
              ),
              _LinhaFicha(
                rotulo: 'Despesas em $nomeMes',
                detalhe: qtdDespesas == 1
                    ? '1 despesa'
                    : '$qtdDespesas despesas',
                valor: _moeda.format(resumo.totalDespesasMes),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Saldo do mês como manchete + barra entrou × saiu.
class _Manchete extends StatelessWidget {
  final String mesAno;
  final String nomeMes;
  final double saldo;
  final double entrou;
  final double saiu;
  final String? maiorGasto;

  const _Manchete({
    required this.mesAno,
    required this.nomeMes,
    required this.saldo,
    required this.entrou,
    required this.saiu,
    required this.maiorGasto,
  });

  @override
  Widget build(BuildContext context) {
    final negativo = saldo < 0;
    final moeda = ResumoCardsSection._moeda;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _capitalizar(mesAno),
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            moeda.format(saldo),
            maxLines: 1,
            style: AppTypography.display.copyWith(
              height: 1.1,
              letterSpacing: -1,
              color: negativo ? AppColors.error : AppColors.onSurface,
              fontFeatures: ResumoCardsSection._tabular,
            ),
          ),
        ),
        Text(
          negativo ? 'Faltou em $nomeMes' : 'Sobrou em $nomeMes',
          style: AppTypography.title.copyWith(
            color: AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 20),
        _BarraFluxo(entrou: entrou, saiu: saiu),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _Legenda(
                cor: AppColors.secondary,
                texto: 'Entrou ${moeda.format(entrou)}',
              ),
            ),
            _Legenda(cor: AppColors.error, texto: 'Saiu ${moeda.format(saiu)}'),
          ],
        ),
        if (maiorGasto != null) ...[
          const SizedBox(height: 8),
          Text(
            maiorGasto!,
            style: AppTypography.label.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  static String _capitalizar(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Barra proporcional: verde = recebido no mês, vermelho = despesas no mês.
/// Sem movimento no mês, fica só a trilha neutra.
class _BarraFluxo extends StatelessWidget {
  final double entrou;
  final double saiu;

  const _BarraFluxo({required this.entrou, required this.saiu});

  @override
  Widget build(BuildContext context) {
    final total = entrou + saiu;
    final fracaoEntrou = total <= 0 ? 0.0 : entrou / total;

    return Semantics(
      label: 'Entrou e saiu no mês',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          // Largura e altura fixas: ColoredBox sem filho some sem isso.
          width: double.infinity,
          height: 8,
          child: total <= 0
              ? const ColoredBox(color: AppColors.surfaceContainerHigh)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (fracaoEntrou > 0)
                      Expanded(
                        flex: (fracaoEntrou * 1000).round().clamp(1, 1000),
                        child: const ColoredBox(color: AppColors.secondary),
                      ),
                    if (fracaoEntrou > 0 && fracaoEntrou < 1)
                      const SizedBox(width: 2),
                    if (fracaoEntrou < 1)
                      Expanded(
                        flex: ((1 - fracaoEntrou) * 1000).round().clamp(
                          1,
                          1000,
                        ),
                        child: const ColoredBox(color: AppColors.error),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  final Color cor;
  final String texto;

  const _Legenda({required this.cor, required this.texto});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          texto,
          style: AppTypography.label.copyWith(
            color: AppColors.onSurfaceVariant,
            fontFeatures: ResumoCardsSection._tabular,
          ),
        ),
      ),
    ],
  );
}

/// Linha da ficha: rótulo e detalhe à esquerda, valor à direita.
class _LinhaFicha extends StatelessWidget {
  final String rotulo;
  final String detalhe;
  final String valor;

  const _LinhaFicha({
    required this.rotulo,
    required this.detalhe,
    required this.valor,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rotulo, style: AppTypography.titleSm),
              const SizedBox(height: 2),
              Text(
                detalhe,
                style: AppTypography.label.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          valor,
          textAlign: TextAlign.right,
          style: AppTypography.headlineXs.copyWith(
            color: AppColors.onSurface,
            fontFeatures: ResumoCardsSection._tabular,
          ),
        ),
      ],
    ),
  );
}
