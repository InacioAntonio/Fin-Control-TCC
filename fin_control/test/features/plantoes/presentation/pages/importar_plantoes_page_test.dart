import 'dart:async';
import 'dart:io';

import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/pages/importar_plantoes_page.dart';
import 'package:fin_control/features/plantoes/presentation/providers/importacao_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/linha_importacao_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const _uti = TipoServico(
  id: 'uti',
  usuarioId: 'u1',
  nome: 'UTI Walfredo',
  valorServico: 125,
);

LinhaImportacao _linha(
  int numero,
  SituacaoLinha situacao, {
  String servico = 'UTI Walfredo',
  TipoServico? existente = _uti,
  double valor = 1500,
  List<String> erros = const [],
}) => LinhaImportacao(
  numero: numero,
  data: DateTime(2026, 10, numero),
  servico: servico,
  servicoExistente: existente,
  valorEsperado: valor,
  situacao: situacao,
  erros: erros,
);

final _previa = PreviaImportacao(
  nomeArquivo: 'meus_plantoes.xlsx',
  linhas: [
    _linha(2, SituacaoLinha.nova),
    _linha(
      3,
      SituacaoLinha.nova,
      servico: 'Sobreaviso Cirúrgico',
      existente: null,
      valor: 800,
    ),
    _linha(4, SituacaoLinha.duplicada),
    _linha(5, SituacaoLinha.erro, erros: const ['Informe a data do plantão']),
  ],
  colunas: const [
    ColunaReconhecida('Hospital', CampoImportacao.servico),
    ColunaReconhecida('Data', CampoImportacao.data),
  ],
);

class _FakeImportacao extends ImportacaoNotifier {
  final AsyncValue<EstadoImportacao> inicial;
  bool escolheu = false;
  bool confirmou = false;

  _FakeImportacao(this.inicial);

  @override
  Future<EstadoImportacao> build() async => switch (inicial) {
    AsyncLoading() => Completer<EstadoImportacao>().future,
    AsyncError(:final error) => throw error,
    _ => inicial.value!,
  };

  @override
  Future<void> escolherPlanilha() async => escolheu = true;

  @override
  Future<void> confirmar() async {
    confirmou = true;
    state = const AsyncData(
      ImportacaoConcluida(ResultadoImportacao(plantoes: 3, servicosCriados: 1)),
    );
  }
}

class _FakeModelo extends ModeloPlanilhaNotifier {
  bool compartilhou = false;

  @override
  Future<void> compartilhar() async => compartilhou = true;
}

Future<_FakeImportacao> _montar(
  WidgetTester tester,
  AsyncValue<EstadoImportacao> estado, {
  _FakeModelo? modelo,
  double escala = 1.0,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);

  final fake = _FakeImportacao(estado);
  await tester.pumpWidget(
    ProviderScope(
      retry: semRetryAutomatico,
      overrides: [
        importacaoProvider.overrideWith(() => fake),
        modeloPlanilhaProvider.overrideWith(() => modelo ?? _FakeModelo()),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ImportarPlantoesPage(),
                  ),
                ),
                child: const Text('Histórico'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Histórico'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return fake;
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('4 estados', () {
    testWidgets('ocioso: os dois atalhos', (tester) async {
      final modelo = _FakeModelo();
      final fake = await _montar(
        tester,
        const AsyncData(ImportacaoOciosa()),
        modelo: modelo,
      );

      expect(find.text('Importar plantões'), findsOneWidget);
      await tester.tap(find.text('Escolher planilha'));
      expect(fake.escolheu, isTrue);
      await tester.tap(find.text('Baixar planilha modelo'));
      expect(modelo.compartilhou, isTrue);
      expect(find.textContaining('Importar 0'), findsNothing);
    });

    testWidgets('lendo o arquivo', (tester) async {
      await _montar(tester, const AsyncLoading());
      expect(find.text('Lendo a planilha...'), findsOneWidget);
    });

    testWidgets('arquivo inválido: mensagem clara e escolher outra', (
      tester,
    ) async {
      final fake = await _montar(
        tester,
        const AsyncError(
          PlanilhaInvalida(
            'Não encontramos as colunas Data, Serviço (local) e Valor '
            'esperado. Use os nomes da planilha modelo.',
          ),
          StackTrace.empty,
        ),
      );
      expect(find.textContaining('Não encontramos as colunas'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      await tester.tap(find.text('Escolher outra planilha'));
      expect(fake.escolheu, isTrue);
    });

    testWidgets('revisão: resumo, serviços novos, colunas e linhas', (
      tester,
    ) async {
      await _montar(tester, AsyncData(ImportacaoEmRevisao(_previa)));

      expect(find.text('2 plantões'), findsOneWidget);
      expect(find.text('prontos para importar'), findsOneWidget);
      expect(find.textContaining('2.300,00'), findsOneWidget);
      expect(find.text('1 serviço novo será criado'), findsOneWidget);
      expect(find.text('Sobreaviso Cirúrgico'), findsWidgets);
      expect(find.text('2 linhas ficam de fora'), findsOneWidget);
      expect(find.text('1 já cadastrada e 1 com erro'), findsOneWidget);
      expect(find.text('Hospital → Serviço (local)'), findsOneWidget);

      await tester.scrollUntilVisible(find.textContaining('Linha 5'), 200);
      expect(find.text('Informe a data do plantão'), findsOneWidget);
      expect(find.text('Importar 2 plantões'), findsOneWidget);
    });
  });

  testWidgets('duplicada marcada entra na conta e no botão', (tester) async {
    await _montar(tester, AsyncData(ImportacaoEmRevisao(_previa)));
    await tester.scrollUntilVisible(find.byType(Checkbox), 200);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    expect(find.text('Importar 3 plantões'), findsOneWidget);
  });

  testWidgets('nada para importar: botão desabilitado', (tester) async {
    await _montar(
      tester,
      AsyncData(
        ImportacaoEmRevisao(
          PreviaImportacao(
            nomeArquivo: 'p.csv',
            linhas: [_linha(2, SituacaoLinha.duplicada)],
            colunas: const [],
          ),
        ),
      ),
    );
    expect(find.text('Importar 0 plantões'), findsOneWidget);
    final botao = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Importar 0 plantões'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(botao.onPressed, isNull);
  });

  testWidgets('gravando: botão carregando e duplicadas bloqueadas', (
    tester,
  ) async {
    await _montar(
      tester,
      AsyncData(ImportacaoEmRevisao(_previa, gravando: true)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(Checkbox), 200);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
  });

  testWidgets('falha na gravação: prévia continua com o erro', (tester) async {
    await _montar(
      tester,
      AsyncData(
        ImportacaoEmRevisao(
          _previa,
          erroGravacao: const SocketException('Failed host lookup'),
        ),
      ),
    );
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    expect(find.textContaining('Nada foi gravado'), findsOneWidget);
    expect(find.text('Importar 2 plantões'), findsOneWidget);
  });

  testWidgets('concluído: volta ao Histórico com o aviso', (tester) async {
    final fake = await _montar(tester, AsyncData(ImportacaoEmRevisao(_previa)));
    await tester.tap(find.text('Importar 2 plantões'));
    await tester.pumpAndSettle();

    expect(fake.confirmou, isTrue);
    expect(find.byType(ImportarPlantoesPage), findsNothing);
    expect(find.text('3 plantões importados'), findsOneWidget);
  });

  group('tela do celular sem estouro', () {
    for (final escala in [1.0, 1.3]) {
      testWidgets('revisão com fonte ${escala}x', (tester) async {
        await _montar(
          tester,
          AsyncData(
            ImportacaoEmRevisao(
              PreviaImportacao(
                nomeArquivo:
                    'planilha_com_um_nome_muito_comprido_de_plantoes_2026.xlsx',
                linhas: [
                  _linha(
                    1000,
                    SituacaoLinha.duplicada,
                    servico: 'Hospital Universitário Walfredo Guedes Pereira',
                    valor: 123456.78,
                  ),
                  ..._previa.linhas,
                ],
                colunas: _previa.colunas,
              ),
            ),
          ),
          escala: escala,
        );
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.textContaining('Linha 1000'), 300);
        expect(tester.takeException(), isNull);
        expect(find.byType(LinhaImportacaoItem), findsWidgets);
      });

      testWidgets('início com fonte ${escala}x', (tester) async {
        await _montar(
          tester,
          const AsyncData(ImportacaoOciosa()),
          escala: escala,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
