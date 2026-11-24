import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:fin_control/core/reactive/financeiro_sync_bridge.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/spacing.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/usecases/importacao_usecases.dart';
import 'package:fin_control/features/plantoes/presentation/providers/importacao_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/importacao_inicio_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/importacao_resumo_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/linha_importacao_item.dart';
import 'package:fin_control/shared/widgets/atoms/form_buttons.dart';
import 'package:fin_control/shared/widgets/molecules/app_feedback.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Importar plantões de uma planilha: escolher → revisar (dry-run) →
/// confirmar em lote (spec da importação, seção 9).
class ImportarPlantoesPage extends ConsumerWidget {
  const ImportarPlantoesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(importacaoProvider);
    final modelo = ref.watch(modeloPlanilhaProvider);
    final notifier = ref.read(importacaoProvider.notifier);

    ref.listen(importacaoProvider, (_, proximo) {
      if (proximo.value case ImportacaoConcluida(:final resultado)) {
        final messenger = ScaffoldMessenger.of(context);
        notificarMutacaoFinanceira(ref);
        Navigator.of(context).pop();
        messenger.mostrarSucesso(
          resultado.plantoes == 1
              ? '1 plantão importado'
              : '${resultado.plantoes} plantões importados',
        );
      }
    });
    ref.listen(modeloPlanilhaProvider, (_, proximo) {
      if (proximo case AsyncError(:final error)) {
        ScaffoldMessenger.of(context).mostrarErro(mensagemAmigavel(error));
      }
    });

    final revisao = switch (estado) {
      AsyncData(value: final ImportacaoEmRevisao r) => r,
      _ => null,
    };

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const ClinicalAppBar(
        title: 'Importar plantões',
        showBackButton: true,
      ),
      body: switch (estado) {
        AsyncLoading() => const _Lendo(),
        AsyncError(:final error) => _ErroArquivo(
          mensagem: mensagemAmigavel(error),
          onEscolherOutra: notifier.escolherPlanilha,
        ),
        AsyncData(value: ImportacaoEmRevisao() && final r) => _Revisao(
          estado: r,
          onAlternar: notifier.alternarDuplicada,
        ),
        AsyncData(value: ImportacaoConcluida()) => const _Lendo(
          texto: 'Importando...',
        ),
        AsyncData() => ImportacaoInicioSection(
          onEscolherPlanilha: notifier.escolherPlanilha,
          onBaixarModelo: ref
              .read(modeloPlanilhaProvider.notifier)
              .compartilhar,
          baixandoModelo: modelo.isLoading,
        ),
      },
      bottomNavigationBar: revisao == null
          ? null
          : _RodapeConfirmacao(
              quantidade: revisao.selecao.quantidade,
              gravando: revisao.gravando,
              onConfirmar: notifier.confirmar,
              onEscolherOutra: notifier.escolherPlanilha,
            ),
    );
  }
}

class _Lendo extends StatelessWidget {
  final String texto;
  const _Lendo({this.texto = 'Lendo a planilha...'});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text(
          texto,
          style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
      ],
    ),
  );
}

class _ErroArquivo extends StatelessWidget {
  final String mensagem;
  final VoidCallback onEscolherOutra;

  const _ErroArquivo({required this.mensagem, required this.onEscolherOutra});

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.tela),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.error),
          const SizedBox(height: 16),
          Text(
            'Não foi possível usar esta planilha',
            textAlign: TextAlign.center,
            style: AppTypography.headlineSm.copyWith(
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            mensagem,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          FormSaveButton(
            isSaving: false,
            label: 'Escolher outra planilha',
            onPressed: onEscolherOutra,
          ),
        ],
      ),
    ),
  );
}

class _Revisao extends StatelessWidget {
  final ImportacaoEmRevisao estado;
  final ValueChanged<int> onAlternar;

  const _Revisao({required this.estado, required this.onAlternar});

  @override
  Widget build(BuildContext context) {
    final previa = estado.previa;
    final selecao = estado.selecao;
    final linhas = previa.linhas;
    final erroGravacao = estado.erroGravacao;

    final cabecalho = <Widget>[
      if (erroGravacao != null) ...[
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.errorContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            erroGravacao is ImportacaoIncompleta
                ? mensagemAmigavel(erroGravacao)
                : '${mensagemAmigavel(erroGravacao)} Nada foi gravado; '
                      'tente de novo.',
            style: AppTypography.body.copyWith(
              color: AppColors.onErrorContainer,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
      Text(
        previa.nomeArquivo,
        style: AppTypography.label.copyWith(color: AppColors.onSurfaceVariant),
        overflow: TextOverflow.ellipsis,
      ),
      const SizedBox(height: 8),
      ImportacaoResumoCard(
        quantidade: selecao.quantidade,
        somaPrevista: selecao.somaPrevista,
        servicosNovos: selecao.servicosNovos,
        duplicadasDeFora: previa.duplicadas - estado.duplicadasIncluidas.length,
        comErro: previa.comErro,
        colunasRenomeadas: [
          for (final c in previa.colunas)
            if (c.foiRenomeada) c,
        ],
      ),
      const SizedBox(height: 24),
      Text('Linhas da planilha', style: AppTypography.title),
      if (previa.duplicadas > 0)
        Text(
          'Marque as duplicadas que devem entrar mesmo assim.',
          style: AppTypography.bodySm.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      const SizedBox(height: 12),
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.tela),
      itemCount: cabecalho.length + linhas.length,
      itemBuilder: (_, i) {
        if (i < cabecalho.length) return cabecalho[i];
        final linha = linhas[i - cabecalho.length];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: LinhaImportacaoItem(
            linha: linha,
            incluida: estado.duplicadasIncluidas.contains(linha.numero),
            onAlternar:
                estado.gravando || linha.situacao != SituacaoLinha.duplicada
                ? null
                : onAlternar,
          ),
        );
      },
    );
  }
}

class _RodapeConfirmacao extends StatelessWidget {
  final int quantidade;
  final bool gravando;
  final VoidCallback onConfirmar;
  final VoidCallback onEscolherOutra;

  const _RodapeConfirmacao({
    required this.quantidade,
    required this.gravando,
    required this.onConfirmar,
    required this.onEscolherOutra,
  });

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surfaceContainerLowest,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.tela,
          12,
          AppSpacing.tela,
          8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FormSaveButton(
              isSaving: gravando,
              label: quantidade == 1
                  ? 'Importar 1 plantão'
                  : 'Importar $quantidade plantões',
              onPressed: quantidade == 0 ? null : onConfirmar,
            ),
            TextButton(
              onPressed: gravando ? null : onEscolherOutra,
              child: const Text('Escolher outra planilha'),
            ),
          ],
        ),
      ),
    ),
  );
}
