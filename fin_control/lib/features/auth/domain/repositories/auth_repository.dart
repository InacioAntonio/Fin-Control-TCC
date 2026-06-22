import 'package:fin_control/features/auth/domain/entities/usuario.dart';

abstract class AuthRepository {
  Future<Usuario> signUp({
    required String nome,
    required String email,
    required String senha,
  });

  Future<Usuario> signIn({required String email, required String senha});

  Future<void> signOut();

  Future<void> updateProfile({required String nome, String? avatarPath});

  Stream<Usuario?> get authStateChanges;

  Future<Usuario?> getUsuarioAtual();
}
