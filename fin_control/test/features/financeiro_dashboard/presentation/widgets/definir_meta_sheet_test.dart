import 'dart:async';

import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/providers/financeiro_dashboard_providers.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/definir_meta_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMetaSave extends MetaSaveNotifier {
  _FakeMetaSave(this.resultado);

  final Future<void> Function() resultado;
  final chamadas = <({String? id, double valor, int alerta, String nome})>[];

  @override
  Future<void> salvar({
    String? id,
    required double valorMeta,
    required int percentualAlerta,
    required String nome,
  }) async {
    chamadas.add((
      id: id,
      valor: valorMeta,
      alerta: percentualAlerta,
      nome: nome,
    ));
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(resultado);
  }
}

void main() {
  Widget app(_FakeMetaSave fake) => ProviderScope(
    retry: semRetryAutomatico,
    overrides: [metaSaveProvider.overrideWith(() => fake)],
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(
                  body: SingleChildScrollView(child: DefinirMetaSheet()),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );

  Future<void> abrir(WidgetTester t, _FakeMetaSave fake) async {
    await t.pumpWidget(app(fake));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  Future<void> preencher(WidgetTester t) async {
    await t.enterText(find.byType(TextField).at(0), 'Reserva');
    await t.enterText(find.byType(TextField).at(1), '5000');
  }

  testWidgets('campos vazios: erro por campo e nada e salvo', (t) async {
    final fake = _FakeMetaSave(() async {});
    await abrir(t, fake);
    await t.tap(find.text('Salvar Meta'));
    await t.pump();

    expect(find.text('Informe um nome para a meta'), findsWidgets);
    expect(fake.chamadas, isEmpty);
  });

  testWidgets('loading e depois sucesso: salva e fecha', (t) async {
    final completer = Completer<void>();
    final fake = _FakeMetaSave(() => completer.future);
    await abrir(t, fake);
    await preencher(t);
    await t.tap(find.text('Salvar Meta'));
    await t.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete();
    await t.pumpAndSettle();

    expect(find.byType(DefinirMetaSheet), findsNothing);
    expect(fake.chamadas.single.valor, 5000);
    expect(fake.chamadas.single.nome, 'Reserva');
    expect(fake.chamadas.single.alerta, 80);
  });

  testWidgets('editar: envia o id da meta, sem criar outra', (t) async {
    final fake = _FakeMetaSave(() async {});
    await t.pumpWidget(
      ProviderScope(
        retry: semRetryAutomatico,
        overrides: [metaSaveProvider.overrideWith(() => fake)],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DefinirMetaSheet(
                metaId: 'meta-9',
                valorMetaAtual: 1200,
                percentualAlertaAtual: 90,
                nomeAtual: 'Viagem',
              ),
            ),
          ),
        ),
      ),
    );

    await t.tap(find.text('Salvar Meta'));
    await t.pumpAndSettle();

    expect(fake.chamadas.single.id, 'meta-9');
    expect(fake.chamadas.single.nome, 'Viagem');
    expect(fake.chamadas.single.valor, 1200);
    expect(fake.chamadas.single.alerta, 90);
  });

  testWidgets('criar: não envia id', (t) async {
    final fake = _FakeMetaSave(() async {});
    await abrir(t, fake);
    await preencher(t);
    await t.tap(find.text('Salvar Meta'));
    await t.pumpAndSettle();

    expect(fake.chamadas.single.id, isNull);
  });

  testWidgets('erro: mensagem amigavel, sheet permanece', (t) async {
    final fake = _FakeMetaSave(() async => throw Exception('Falha ao gravar'));
    await abrir(t, fake);
    await preencher(t);
    await t.tap(find.text('Salvar Meta'));
    await t.pumpAndSettle();

    expect(find.text('Falha ao gravar'), findsOneWidget);
    expect(find.byType(DefinirMetaSheet), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
