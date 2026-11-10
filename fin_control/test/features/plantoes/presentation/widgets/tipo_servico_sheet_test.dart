import 'dart:async';

import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/tipo_servico_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockCreate extends Mock implements CreateTipoServicoUseCase {}

class MockUpdate extends Mock implements UpdateTipoServicoUseCase {}

class MockGetUsuario extends Mock implements GetUsuarioAtualUseCase {}

class _FakeTipo extends Fake implements TipoServico {}

void main() {
  late MockCreate create;
  late MockUpdate update;
  late MockGetUsuario getUsuario;
  var salvos = 0;

  setUpAll(() => registerFallbackValue(_FakeTipo()));

  setUp(() async {
    create = MockCreate();
    update = MockUpdate();
    getUsuario = MockGetUsuario();
    salvos = 0;
    await getIt.reset();
    getIt.registerSingleton<CreateTipoServicoUseCase>(create);
    getIt.registerSingleton<UpdateTipoServicoUseCase>(update);
    getIt.registerSingleton<GetUsuarioAtualUseCase>(getUsuario);
    when(() => getUsuario()).thenAnswer(
      (_) async => const Usuario(id: 'u1', email: 'a@b.c', nome: 'Ana'),
    );
  });

  tearDown(() async => getIt.reset());

  Widget app({TipoServico? tipo}) => ProviderScope(
    retry: semRetryAutomatico,
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  body: SingleChildScrollView(
                    child: TipoServicoSheet(
                      tipoServico: tipo,
                      onSave: () => salvos++,
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );

  Future<void> abrir(WidgetTester t, {TipoServico? tipo}) async {
    await t.pumpWidget(app(tipo: tipo));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  Future<void> preencher(WidgetTester t) async {
    await t.enterText(find.byType(TextField).at(0), 'UTI Adulto');
    await t.enterText(find.byType(TextField).at(2), '120');
  }

  testWidgets('campos vazios: erro por campo e nada e salvo', (t) async {
    await abrir(t);
    await t.tap(find.text('Cadastrar Serviço'));
    await t.pump();

    expect(
      find.text('Informe o nome do vínculo ou especialidade'),
      findsWidgets,
    );
    verifyNever(() => create(any()));
  });

  testWidgets('loading e depois sucesso: cria, avisa e fecha', (t) async {
    final completer = Completer<TipoServico>();
    when(() => create(any())).thenAnswer((_) => completer.future);

    await abrir(t);
    await preencher(t);
    await t.tap(find.text('Cadastrar Serviço'));
    await t.pump();
    await t.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(_FakeTipo());
    await t.pumpAndSettle();

    expect(find.byType(TipoServicoSheet), findsNothing);
    expect(salvos, 1);
    final captured =
        verify(() => create(captureAny())).captured.single as TipoServico;
    expect(captured.usuarioId, 'u1');
    expect(captured.nome, 'UTI Adulto');
    expect(captured.valorServico, 120);
  });

  testWidgets('erro: mensagem amigavel, permanece aberto', (t) async {
    when(() => create(any())).thenThrow(Exception('Nome já existe'));

    await abrir(t);
    await preencher(t);
    await t.tap(find.text('Cadastrar Serviço'));
    await t.pumpAndSettle();

    expect(find.text('Nome já existe'), findsOneWidget);
    expect(find.byType(TipoServicoSheet), findsOneWidget);
    expect(salvos, 0);
  });

  testWidgets('edicao: usa update e preserva id e usuario', (t) async {
    const existente = TipoServico(
      id: 't9',
      usuarioId: 'u9',
      nome: 'PS',
      valorServico: 90,
    );
    when(() => update(any())).thenAnswer((_) async => _FakeTipo());

    await abrir(t, tipo: existente);
    await t.tap(find.text('Salvar Alterações'));
    await t.pumpAndSettle();

    final captured =
        verify(() => update(captureAny())).captured.single as TipoServico;
    expect(captured.id, 't9');
    expect(captured.usuarioId, 'u9');
    expect(salvos, 1);
  });
}
