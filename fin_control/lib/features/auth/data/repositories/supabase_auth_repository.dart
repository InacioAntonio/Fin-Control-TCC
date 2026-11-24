import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';
import 'package:fin_control/features/auth/data/models/usuario_model.dart';

class SupabaseAuthRepository implements AuthRepository {
  final SupabaseClient _client;

  SupabaseAuthRepository(this._client);

  @override
  Future<Usuario> signUp({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: senha,
      data: {'nome': nome},
    );

    if (response.user == null) {
      throw Exception('Erro ao criar usuário: retorno vazio');
    }

    return UsuarioModel(id: response.user!.id, nome: nome, email: email);
  }

  @override
  Future<Usuario> signIn({required String email, required String senha}) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: senha,
    );

    if (response.user == null) {
      throw Exception('Erro ao autenticar: credenciais inválidas');
    }

    try {
      final profile = await _client
          .from('profiles')
          .select()
          .eq('id', response.user!.id)
          .single();

      return UsuarioModel.fromJson(profile);
    } catch (e) {
      return UsuarioModel(
        id: response.user!.id,
        nome: (response.user!.userMetadata?['nome'] as String?) ?? 'Sem Nome',
        email: response.user!.email ?? '',
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<void> updateProfile({required String nome, String? avatarPath}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Usuário não autenticado');
    final userId = user.id;
    final email = user.email;
    if (email == null) throw Exception('Usuário sem email');

    final data = <String, dynamic>{'nome': nome, 'email': email};

    if (avatarPath != null) {
      final ext = avatarPath.split('.').last;
      final uploadPath = '$userId/avatar.$ext';
      await _client.storage
          .from('avatars')
          .upload(
            uploadPath,
            File(avatarPath),
            fileOptions: const FileOptions(upsert: true),
          );
      final avatarUrl = _client.storage
          .from('avatars')
          .getPublicUrl(uploadPath);
      data['avatar_url'] = avatarUrl;
    }

    await _client.from('profiles').upsert({'id': userId, ...data});

    await _client.auth.updateUser(UserAttributes(data: {'nome': nome}));
  }

  @override
  Stream<Usuario?> get authStateChanges {
    return _client.auth.onAuthStateChange.asyncMap((data) async {
      final session = data.session;
      if (session == null) return null;

      return _usuarioFromSession(session);
    });
  }

  @override
  Future<Usuario?> getUsuarioAtual() async {
    final session = _client.auth.currentSession;
    if (session == null) return null;

    return _usuarioFromSession(session);
  }

  Future<Usuario?> _usuarioFromSession(Session session) async {
    try {
      final profile = await _client
          .from('profiles')
          .select()
          .eq('id', session.user.id)
          .single();

      return UsuarioModel.fromJson(profile);
    } catch (e) {
      return UsuarioModel(
        id: session.user.id,
        nome: (session.user.userMetadata?['nome'] as String?) ?? 'Sem Nome',
        email: session.user.email ?? '',
        avatarUrl: session.user.userMetadata?['avatar_url'] as String?,
      );
    }
  }
}
