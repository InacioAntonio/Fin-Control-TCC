import 'dart:async';

import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/auth/presentation/pages/register_page.dart';
import 'package:fin_control/features/auth/presentation/widgets/register_form.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSignUpUseCase extends Mock implements SignUpUseCase {}

void main() {
  late MockSignUpUseCase mockSignUp;

  const ana = Usuario(id: '1', email: 'ana@test.com', nome: 'Dra. Ana');

  setUp(() async {
    mockSignUp = MockSignUpUseCase();
    await getIt.reset();
    getIt.registerSingleton<SignUpUseCase>(mockSignUp);
  });

  tearDown(() async => getIt.reset());

  /// Abre o formulário numa rota empilhada, para validar o `pop` após sucesso.
  Widget app() => ProviderScope(
    retry: semRetryAutomatico,
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const RegisterPage()),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );

  Future<void> abrir(WidgetTester t) async {
    await t.pumpWidget(app());
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  Future<void> preencher(
    WidgetTester t, {
    String nome = '',
    String email = '',
    String senha = '',
    String confirma = '',
  }) async {
    final f = find.byType(TextField);
    await t.enterText(f.at(0), nome);
    await t.enterText(f.at(1), email);
    await t.enterText(f.at(2), senha);
    await t.enterText(f.at(3), confirma);
  }

  Future<void> cadastrar(WidgetTester t) async {
    await t.ensureVisible(find.text('Cadastrar'));
    await t.tap(find.text('Cadastrar'));
  }

  When<Future<Usuario>> stubSignUp() => when(
    () => mockSignUp(
      email: any(named: 'email'),
      senha: any(named: 'senha'),
      nome: any(named: 'nome'),
    ),
  );

  void verifyNenhumCadastro() => verifyNever(
    () => mockSignUp(
      email: any(named: 'email'),
      senha: any(named: 'senha'),
      nome: any(named: 'nome'),
    ),
  );

  group('RegisterForm - validação por campo', () {
    testWidgets('campos vazios mostram erro em cada campo e não cadastram', (
      t,
    ) async {
      await abrir(t);
      await cadastrar(t);
      await t.pump();

      expect(find.text('Informe seu nome completo'), findsOneWidget);
      expect(find.text('Informe o seu e-mail'), findsOneWidget);
      expect(
        find.text('A senha deve ter pelo menos 6 caracteres'),
        findsOneWidget,
      );
      expect(find.text('Confirme sua senha'), findsOneWidget);
      verifyNenhumCadastro();
    });

    testWidgets('senhas diferentes mostram erro na confirmação', (t) async {
      await abrir(t);
      await preencher(
        t,
        nome: 'Dra. Ana',
        email: 'ana@test.com',
        senha: '123456',
        confirma: '654321',
      );
      await cadastrar(t);
      await t.pump();

      expect(find.text('As senhas não coincidem.'), findsOneWidget);
      verifyNenhumCadastro();
    });

    testWidgets('digitar limpa o erro apenas do campo editado', (t) async {
      await abrir(t);
      await cadastrar(t);
      await t.pump();

      await t.enterText(find.byType(TextField).at(0), 'Dra. Ana');
      await t.pump();

      expect(find.text('Informe seu nome completo'), findsNothing);
      expect(find.text('Informe o seu e-mail'), findsOneWidget);
    });
  });

  group('RegisterForm - estados da requisição', () {
    testWidgets('loading: mostra indicador e evita duplo envio', (t) async {
      final completer = Completer<Usuario>();
      stubSignUp().thenAnswer((_) => completer.future);

      await abrir(t);
      await preencher(
        t,
        nome: 'Dra. Ana',
        email: 'ana@test.com',
        senha: '123456',
        confirma: '123456',
      );
      await cadastrar(t);
      await t.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Cadastrar'), findsNothing);

      await t.tap(find.byType(CircularProgressIndicator));
      await t.pump();
      verify(
        () => mockSignUp(
          email: 'ana@test.com',
          senha: '123456',
          nome: 'Dra. Ana',
        ),
      ).called(1);

      completer.complete(ana);
      await t.pumpAndSettle();
    });

    testWidgets('sucesso: cadastra com dados aparados e fecha a tela', (
      t,
    ) async {
      stubSignUp().thenAnswer((_) async => ana);

      await abrir(t);
      await preencher(
        t,
        nome: '  Dra. Ana ',
        email: ' ana@test.com ',
        senha: '123456',
        confirma: '123456',
      );
      await cadastrar(t);
      await t.pumpAndSettle();

      verify(
        () => mockSignUp(
          email: 'ana@test.com',
          senha: '123456',
          nome: 'Dra. Ana',
        ),
      ).called(1);
      expect(find.byType(RegisterForm), findsNothing);
      expect(find.text('abrir'), findsOneWidget);
    });

    testWidgets('erro: mensagem amigável, tela permanece e botão volta', (
      t,
    ) async {
      stubSignUp().thenThrow(Exception('E-mail já cadastrado'));

      await abrir(t);
      await preencher(
        t,
        nome: 'Dra. Ana',
        email: 'ana@test.com',
        senha: '123456',
        confirma: '123456',
      );
      await cadastrar(t);
      await t.pumpAndSettle();

      expect(find.text('E-mail já cadastrado'), findsOneWidget);
      expect(find.textContaining('Exception:'), findsNothing);
      expect(find.byType(RegisterForm), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Cadastrar'), findsOneWidget);
    });
  });
}
