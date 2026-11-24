import 'dart:async';

import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/auth/presentation/pages/login_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSignInUseCase extends Mock implements SignInUseCase {}

void main() {
  late MockSignInUseCase mockSignIn;

  setUp(() async {
    mockSignIn = MockSignInUseCase();
    await getIt.reset();
    getIt.registerSingleton<SignInUseCase>(mockSignIn);
  });

  tearDown(() async => getIt.reset());

  Widget app() => const ProviderScope(
    retry: semRetryAutomatico,
    child: MaterialApp(home: LoginPage()),
  );

  Finder entrar() => find.text('Entrar');

  Future<void> preencher(
    WidgetTester t, {
    String email = '',
    String senha = '',
  }) async {
    await t.enterText(find.byType(TextField).at(0), email);
    await t.enterText(find.byType(TextField).at(1), senha);
  }

  When<Future<Usuario>> stubSignIn() => when(
    () => mockSignIn(
      email: any(named: 'email'),
      senha: any(named: 'senha'),
    ),
  );

  void verifyNenhumLogin() => verifyNever(
    () => mockSignIn(
      email: any(named: 'email'),
      senha: any(named: 'senha'),
    ),
  );

  group('LoginForm - validação por campo', () {
    testWidgets(
      'campos vazios mostram erro em cada campo e não chamam o login',
      (t) async {
        await t.pumpWidget(app());
        await t.tap(entrar());
        await t.pump();

        expect(find.text('Informe o seu e-mail'), findsOneWidget);
        expect(find.text('Informe a sua senha'), findsOneWidget);
        verifyNenhumLogin();
      },
    );

    testWidgets('e-mail inválido mostra apenas o erro de e-mail', (t) async {
      await t.pumpWidget(app());
      await preencher(t, email: 'sem-arroba', senha: '123456');
      await t.tap(entrar());
      await t.pump();

      expect(find.text('Informe um e-mail válido'), findsOneWidget);
      expect(find.text('Informe a sua senha'), findsNothing);
      verifyNenhumLogin();
    });

    testWidgets('digitar no campo limpa o erro daquele campo', (t) async {
      await t.pumpWidget(app());
      await t.tap(entrar());
      await t.pump();
      expect(find.text('Informe o seu e-mail'), findsOneWidget);

      await t.enterText(find.byType(TextField).at(0), 'a');
      await t.pump();

      expect(find.text('Informe o seu e-mail'), findsNothing);
      expect(find.text('Informe a sua senha'), findsOneWidget);
    });
  });

  group('LoginForm - estados da requisição', () {
    testWidgets('loading: mostra indicador e ignora novo toque', (t) async {
      final completer = Completer<Usuario>();
      stubSignIn().thenAnswer((_) => completer.future);

      await t.pumpWidget(app());
      await preencher(t, email: 'medico@test.com', senha: '123456');
      await t.tap(entrar());
      await t.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(entrar(), findsNothing);

      await t.tap(find.byType(CircularProgressIndicator));
      await t.pump();
      verify(
        () => mockSignIn(email: 'medico@test.com', senha: '123456'),
      ).called(1);

      completer.completeError(Exception('falhou'));
      await t.pumpAndSettle();
    });

    testWidgets('erro: mensagem amigável, botão volta, sem exceção crua', (
      t,
    ) async {
      stubSignIn().thenThrow(Exception('Credenciais recusadas pelo servidor'));

      await t.pumpWidget(app());
      await preencher(t, email: '  medico@test.com ', senha: '123456');
      await t.tap(entrar());
      await t.pumpAndSettle();

      expect(find.text('Credenciais recusadas pelo servidor'), findsOneWidget);
      expect(find.textContaining('Exception:'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(entrar(), findsOneWidget);
      verify(
        () => mockSignIn(email: 'medico@test.com', senha: '123456'),
      ).called(1);
    });

    testWidgets('erro desconhecido usa mensagem genérica em português', (
      t,
    ) async {
      stubSignIn().thenThrow(ArgumentError('detalhe interno'));

      await t.pumpWidget(app());
      await preencher(t, email: 'medico@test.com', senha: '123456');
      await t.tap(entrar());
      await t.pumpAndSettle();

      expect(
        find.text('Ocorreu um erro inesperado. Tente novamente.'),
        findsOneWidget,
      );
      expect(find.textContaining('detalhe interno'), findsNothing);
    });
  });

  testWidgets('alternar visibilidade da senha', (t) async {
    await t.pumpWidget(app());
    TextField senha() => t.widget<TextField>(find.byType(TextField).at(1));
    expect(senha().obscureText, isTrue);

    await t.tap(find.byIcon(Icons.visibility_off));
    await t.pump();

    expect(senha().obscureText, isFalse);
  });
}
