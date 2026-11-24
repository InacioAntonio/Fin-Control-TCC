import 'dart:async';

import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/presentation/providers/despesas_providers.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/presentation/providers/exportacao_providers.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/exportar_filtros_sheet.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _tipos = [
  TipoServico(
    id: 'uti',
    usuarioId: 'u',
    nome: 'UTI Walfredo 12h',
    valorServico: 1500,
  ),
  TipoServico(id: 'ps', usuarioId: 'u', nome: 'PS Clóvis', valorServico: 2400),
];

class _FakeTipos extends TiposServicoNotifier {
  final Future<List<TipoServico>> Function() resposta;
  _FakeTipos(this.resposta);

  @override
  Future<List<TipoServico>> build() => resposta();
}

class _FakeCategorias extends CategoriasDespesaNotifier {
  @override
  Future<List<CategoriaDespesa>> build() async => const [
    CategoriaDespesa(id: 'c1', nome: 'Combustível'),
    CategoriaDespesa(id: 'c2', nome: 'Aluguel consultório'),
    // Cópia do usuário com o mesmo nome da do sistema (caso real no banco).
    CategoriaDespesa(id: 'c3', nome: 'Combustível'),
  ];
}

class _FakeExportar extends ExportarRelatorioNotifier {
  final Future<ArquivoExportado?> Function() resposta;
  final filtros = <FiltroExportacao>[];
  _FakeExportar(this.resposta);

  @override
  Future<void> exportar(FiltroExportacao filtro) async {
    filtros.add(filtro);
    state = const AsyncLoading();
    state = await AsyncValue.guard(resposta);
  }
}

const _arquivo = ArquivoExportado(
  nome: 'fincontrol_plantoes_2026-10.xlsx',
  bytes: [1],
);

/// Abre a folha como no app (showAppBottomSheet), para testar fechar e
/// snackbar de verdade.
Future<void> _abrir(
  WidgetTester tester, {
  required _FakeExportar exportar,
  Future<List<TipoServico>> Function()? tipos,
  TipoRelatorio relatorio = TipoRelatorio.plantoes,
}) async {
  // Mesmo tamanho do emulador (1080x2400, densidade 2,625).
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: semRetryAutomatico,
      overrides: [
        tiposServicoProvider.overrideWith(
          () => _FakeTipos(tipos ?? () async => _tipos),
        ),
        exportarRelatorioProvider.overrideWith(() => exportar),
        categoriasDespesaProvider.overrideWith(_FakeCategorias.new),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => context.showAppBottomSheet<void>(
                title: relatorio.label,
                child: ExportarFiltrosSheet(
                  relatorio: relatorio,
                  mesPadrao: DateTime(2026, 10, 14),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

IconButton _seta(WidgetTester tester, String tooltip) =>
    tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip(tooltip),
        matching: find.byType(IconButton),
      ),
    );

Future<void> _gerar(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Gerar planilha'));
  await tester.tap(find.text('Gerar planilha'));
}

void main() {
  testWidgets('Plantões: seções, valores padrão e serviços cadastrados', (
    tester,
  ) async {
    await _abrir(tester, exportar: _FakeExportar(() async => _arquivo));

    for (final secao in ['PERÍODO', 'SERVIÇOS', 'STATUS', 'FORMATO']) {
      expect(find.text(secao), findsOneWidget, reason: secao);
    }
    expect(find.text('out/2026'), findsNWidgets(2)); // De e Até
    for (final chip in ['Todos', 'UTI Walfredo 12h', 'PS Clóvis']) {
      expect(find.text(chip), findsWidgets, reason: chip);
    }
    for (final s in ['A receber', 'Recebidos', 'Divergentes']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.text('Excel (.xlsx)'), findsOneWidget);
    expect(find.text('CSV'), findsOneWidget);
  });

  testWidgets('período: "até" nunca fica antes de "de"', (tester) async {
    await _abrir(tester, exportar: _FakeExportar(() async => _arquivo));

    // Mesmo mês: De não avança e Até não recua.
    expect(_seta(tester, 'De: próximo mês').onPressed, isNull);
    expect(_seta(tester, 'Até: mês anterior').onPressed, isNull);

    await tester.tap(find.byTooltip('Até: próximo mês'));
    await tester.pump();
    expect(find.text('nov/2026'), findsOneWidget);
    expect(_seta(tester, 'De: próximo mês').onPressed, isNotNull);

    await tester.tap(find.byTooltip('De: próximo mês'));
    await tester.pump();
    expect(find.text('nov/2026'), findsNWidgets(2));
    expect(_seta(tester, 'De: próximo mês').onPressed, isNull);

    // Virada de ano para trás.
    for (var i = 0; i < 11; i++) {
      await tester.tap(find.byTooltip('De: mês anterior'));
      await tester.pump();
    }
    expect(find.text('dez/2025'), findsOneWidget);
  });

  testWidgets('envia exatamente o filtro escolhido', (tester) async {
    final exportar = _FakeExportar(() async => _arquivo);
    await _abrir(tester, exportar: exportar);

    await tester.tap(find.text('UTI Walfredo 12h'));
    await tester.tap(find.text('A receber'));
    await tester.tap(find.byTooltip('Até: próximo mês'));
    await tester.ensureVisible(find.text('CSV'));
    await tester.tap(find.text('CSV'));
    await tester.pump();
    await _gerar(tester);
    await tester.pump();

    final f = exportar.filtros.single;
    expect(f.relatorio, TipoRelatorio.plantoes);
    expect(f.mesInicial, DateTime(2026, 10));
    expect(f.mesFinal, DateTime(2026, 11));
    expect(f.servicos, {'uti': 'UTI Walfredo 12h'});
    expect(f.status, FiltroStatusPlantao.aReceber);
    expect(f.formato, FormatoArquivo.csv);
  });

  testWidgets('"Todos" limpa a seleção de serviços', (tester) async {
    final exportar = _FakeExportar(() async => _arquivo);
    await _abrir(tester, exportar: exportar);

    await tester.tap(find.text('UTI Walfredo 12h'));
    await tester.tap(find.text('PS Clóvis'));
    await tester.pump();
    await tester.tap(find.text('Todos').first);
    await tester.pump();
    await _gerar(tester);
    await tester.pump();

    expect(exportar.filtros.single.servicos, isEmpty);
  });

  testWidgets('carregando: botão bloqueado, sem segundo envio', (tester) async {
    final pendente = Completer<ArquivoExportado>();
    final exportar = _FakeExportar(() => pendente.future);
    await _abrir(tester, exportar: exportar);

    await _gerar(tester);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final botao = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(botao.onPressed, isNull);
    expect(exportar.filtros, hasLength(1));

    pendente.complete(_arquivo);
    await tester.pumpAndSettle();
  });

  testWidgets('erro: mensagem amigável e a folha continua aberta', (
    tester,
  ) async {
    await _abrir(
      tester,
      exportar: _FakeExportar(
        () async => throw Exception('Falha ao gerar a planilha.'),
      ),
    );

    await _gerar(tester);
    await tester.pumpAndSettle();

    expect(find.text('Falha ao gerar a planilha.'), findsOneWidget);
    expect(find.text('Gerar planilha'), findsOneWidget);
  });

  testWidgets('sucesso: fecha a folha e avisa com o nome do arquivo', (
    tester,
  ) async {
    await _abrir(tester, exportar: _FakeExportar(() async => _arquivo));

    await _gerar(tester);
    await tester.pumpAndSettle();

    expect(find.text('Gerar planilha'), findsNothing);
    expect(
      find.textContaining('fincontrol_plantoes_2026-10.xlsx'),
      findsOneWidget,
    );
  });

  testWidgets('serviços não carregaram: aviso e exporta com todos', (
    tester,
  ) async {
    final exportar = _FakeExportar(() async => _arquivo);
    await _abrir(
      tester,
      exportar: exportar,
      tipos: () async => throw Exception('sem rede'),
    );

    expect(
      find.text(
        'Não foi possível carregar os serviços. A planilha sai com todos.',
      ),
      findsOneWidget,
    );
    await _gerar(tester);
    await tester.pump();
    expect(exportar.filtros.single.servicos, isEmpty);
  });

  group('Cada relatório mostra só os seus filtros', () {
    Future<void> secoes(
      WidgetTester tester,
      TipoRelatorio r,
      List<String> esperadas,
    ) async {
      await _abrir(
        tester,
        exportar: _FakeExportar(() async => _arquivo),
        relatorio: r,
      );
      const todas = [
        'PERÍODO',
        'SERVIÇOS',
        'STATUS',
        'GLOSA',
        'CATEGORIAS',
        'FORMATO',
      ];
      for (final s in todas) {
        expect(
          find.text(s),
          esperadas.contains(s) ? findsOneWidget : findsNothing,
          reason: '${r.label}: $s',
        );
      }
    }

    testWidgets('Pagamentos: período, serviços, glosa, formato', (
      tester,
    ) async {
      await secoes(tester, TipoRelatorio.pagamentos, [
        'PERÍODO',
        'SERVIÇOS',
        'GLOSA',
        'FORMATO',
      ]);
    });

    testWidgets('Despesas: período, categorias, formato', (tester) async {
      await secoes(tester, TipoRelatorio.despesas, [
        'PERÍODO',
        'CATEGORIAS',
        'FORMATO',
      ]);
    });

    testWidgets('Balanço: só período e formato', (tester) async {
      await secoes(tester, TipoRelatorio.balanco, ['PERÍODO', 'FORMATO']);
    });

    testWidgets('Por serviço: só período e formato', (tester) async {
      await secoes(tester, TipoRelatorio.porServico, ['PERÍODO', 'FORMATO']);
    });

    testWidgets('Completo: só período (sempre Excel)', (tester) async {
      await secoes(tester, TipoRelatorio.completo, ['PERÍODO']);
    });
  });

  testWidgets('Pagamentos: envia serviço e "só com glosa"', (tester) async {
    final exportar = _FakeExportar(() async => _arquivo);
    await _abrir(
      tester,
      exportar: exportar,
      relatorio: TipoRelatorio.pagamentos,
    );

    await tester.tap(find.text('PS Clóvis'));
    await tester.tap(find.text('Só com glosa'));
    await tester.pump();
    await _gerar(tester);
    await tester.pump();

    final f = exportar.filtros.single;
    expect(f.relatorio, TipoRelatorio.pagamentos);
    expect(f.servicos, {'ps': 'PS Clóvis'});
    expect(f.soComGlosa, isTrue);
  });

  testWidgets('Despesas: um chip por nome e envia as categorias escolhidas', (
    tester,
  ) async {
    final exportar = _FakeExportar(() async => _arquivo);
    await _abrir(tester, exportar: exportar, relatorio: TipoRelatorio.despesas);

    expect(find.text('Combustível'), findsOneWidget);
    await tester.tap(find.text('Aluguel consultório'));
    await tester.ensureVisible(find.text('CSV'));
    await tester.tap(find.text('CSV'));
    await tester.pump();
    await _gerar(tester);
    await tester.pump();

    final f = exportar.filtros.single;
    expect(f.relatorio, TipoRelatorio.despesas);
    expect(f.categorias, {'Aluguel consultório': 'Aluguel consultório'});
    expect(f.servicos, isEmpty);
    expect(f.formato, FormatoArquivo.csv);
  });

  testWidgets('Completo: gera sempre em Excel', (tester) async {
    final exportar = _FakeExportar(() async => _arquivo);
    await _abrir(tester, exportar: exportar, relatorio: TipoRelatorio.completo);

    await _gerar(tester);
    await tester.pump();

    final f = exportar.filtros.single;
    expect(f.relatorio, TipoRelatorio.completo);
    expect(f.formato, FormatoArquivo.xlsx);
    expect(f.validar(), isNull);
  });

  testWidgets(
    'fechou o compartilhar sem escolher: folha continua aberta, sem aviso',
    (tester) async {
      final exportar = _FakeExportar(() async => null);
      await _abrir(tester, exportar: exportar);

      await _gerar(tester);
      await tester.pumpAndSettle();

      expect(find.text('Gerar planilha'), findsOneWidget);
      expect(find.textContaining('Planilha gerada'), findsNothing);
      expect(exportar.filtros, hasLength(1));
    },
  );
}
