import 'dart:async';

import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/update_profile_usecase.dart';
import 'package:fin_control/features/auth/presentation/pages/profile_page.dart';
import 'package:fin_control/features/auth/presentation/widgets/profile_form.dart';
import 'package:fin_control/features/dashboard/presentation/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetUsuarioAtual extends Mock implements GetUsuarioAtualUseCase {}

class MockUpdateProfile extends Mock implements UpdateProfileUseCase {}

void main() {
  late MockGetUsuarioAtual getUsuario;
  late MockUpdateProfile updateProfile;

  const ana = Usuario(id: '1', email: 'ana@test.com', nome: 'Dra. Ana');

  setUp(() async {
    getUsuario = MockGetUsuarioAtual();
    updateProfile = MockUpdateProfile();
    await getIt.reset();
    getIt.registerSingleton<GetUsuarioAtualUseCase>(getUsuario);
    getIt.registerSingleton<UpdateProfileUseCase>(updateProfile);
  });

  tearDown(() async => getIt.reset());

  Widget app() => ProviderScope(
    retry: semRetryAutomatico,
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfilePage()),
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
    await t.pump();
  }

  group('ProfilePage - contrato de estados', () {
    testWidgets('1. Loading: indicador de progresso enquanto carrega', (
      t,
    ) async {
      final completer = Completer<Usuario?>();
      when(() => getUsuario()).thenAnswer((_) => completer.future);

      await abrir(t);
      await t.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Meu Perfil'), findsOneWidget);

      completer.complete(ana);
      await t.pumpAndSettle();
    });

    testWidgets('2. Data: preenche nome e e-mail do usuário', (t) async {
      when(() => getUsuario()).thenAnswer((_) async => ana);

      await abrir(t);
      await t.pumpAndSettle();

      expect(find.byType(ProfileForm), findsOneWidget);
      expect(find.text('Dra. Ana'), findsOneWidget);
      expect(find.text('ana@test.com'), findsOneWidget);
    });

    testWidgets('3. Empty: sem usuário mantém o formulário vazio operante', (
      t,
    ) async {
      when(() => getUsuario()).thenAnswer((_) async => null);

      await abrir(t);
      await t.pumpAndSettle();

      expect(find.byType(ProfileForm), findsOneWidget);
      expect(find.text('Salvar'), findsOneWidget);
    });

    testWidgets('4. Error: mensagem e retry recarrega o usuário', (t) async {
      when(() => getUsuario()).thenThrow(Exception('Falha ao carregar'));

      await abrir(t);
      await t.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Falha ao carregar'), findsOneWidget);

      when(() => getUsuario()).thenAnswer((_) async => ana);
      await t.tap(find.text('Tentar novamente'));
      await t.pumpAndSettle();

      expect(find.byType(ProfileForm), findsOneWidget);
    });
  });

  group('ProfilePage - salvar', () {
    testWidgets('nome vazio mostra erro no campo e não chama o use case', (
      t,
    ) async {
      when(() => getUsuario()).thenAnswer((_) async => ana);

      await abrir(t);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).at(0), '   ');
      await t.tap(find.text('Salvar'));
      await t.pump();

      expect(find.text('O nome é obrigatório'), findsOneWidget);
      verifyNever(
        () => updateProfile(
          nome: any(named: 'nome'),
          avatarPath: any(named: 'avatarPath'),
        ),
      );
    });

    testWidgets('sucesso: salva com nome aparado e fecha a tela', (t) async {
      when(() => getUsuario()).thenAnswer((_) async => ana);
      when(
        () => updateProfile(
          nome: any(named: 'nome'),
          avatarPath: any(named: 'avatarPath'),
        ),
      ).thenAnswer((_) async {});

      await abrir(t);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).at(0), '  Dra. Ana Maria ');
      await t.tap(find.text('Salvar'));
      await t.pumpAndSettle();

      verify(
        () => updateProfile(nome: 'Dra. Ana Maria', avatarPath: null),
      ).called(1);
      expect(find.byType(ProfilePage), findsNothing);
      expect(find.text('Perfil atualizado com sucesso'), findsOneWidget);
    });

    testWidgets('erro ao salvar: mantém a tela e mostra mensagem amigável', (
      t,
    ) async {
      when(() => getUsuario()).thenAnswer((_) async => ana);
      when(
        () => updateProfile(
          nome: any(named: 'nome'),
          avatarPath: any(named: 'avatarPath'),
        ),
      ).thenThrow(Exception('Servidor indisponível'));

      await abrir(t);
      await t.pumpAndSettle();
      await t.tap(find.text('Salvar'));
      await t.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('Servidor indisponível'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}
