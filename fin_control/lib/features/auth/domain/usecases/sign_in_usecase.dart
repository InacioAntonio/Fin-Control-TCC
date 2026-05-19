import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';

class SignInUseCase {
  final AuthRepository _repository;

  const SignInUseCase(this._repository);

  Future<Usuario> call({required String email, required String senha}) {
    return _repository.signIn(email: email, senha: senha);
  }
}
