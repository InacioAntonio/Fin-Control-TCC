import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/update_profile_usecase.dart';

/// Usuário autenticado da sessão. `null` = sem sessão (UI deve ir ao login).
class UsuarioAtualNotifier extends AsyncNotifier<Usuario?> {
  @override
  Future<Usuario?> build() => getIt<GetUsuarioAtualUseCase>()();

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => getIt<GetUsuarioAtualUseCase>()());
  }

  Future<void> signOut() async {
    await getIt<SignOutUseCase>()();
    state = const AsyncData(null);
  }
}

final usuarioAtualProvider =
    AsyncNotifierProvider<UsuarioAtualNotifier, Usuario?>(
      UsuarioAtualNotifier.new,
    );

/// Ação de login. Estado: data = ocioso/sucesso, loading, error.
class SignInNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> entrar({required String email, required String senha}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => getIt<SignInUseCase>()(email: email, senha: senha),
    );
    if (!state.hasError) ref.invalidate(usuarioAtualProvider);
  }
}

final signInProvider = AsyncNotifierProvider.autoDispose<SignInNotifier, void>(
  SignInNotifier.new,
);

/// Ação de cadastro. Mesmo contrato de [SignInNotifier].
class SignUpNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => getIt<SignUpUseCase>()(nome: nome, email: email, senha: senha),
    );
  }
}

final signUpProvider = AsyncNotifierProvider.autoDispose<SignUpNotifier, void>(
  SignUpNotifier.new,
);

/// Ação de atualizar perfil. Ao concluir, invalida o usuário da sessão.
class ProfileSaveNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> salvar({required String nome, String? avatarPath}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => getIt<UpdateProfileUseCase>()(nome: nome, avatarPath: avatarPath),
    );
    if (!state.hasError) ref.invalidate(usuarioAtualProvider);
  }
}

final profileSaveProvider =
    AsyncNotifierProvider.autoDispose<ProfileSaveNotifier, void>(
      ProfileSaveNotifier.new,
    );
