import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';

class SignUpUseCase {
  final AuthRepository _repository;

  const SignUpUseCase(this._repository);

  Future<Usuario> call({
    required String email,
    required String senha,
    required String nome,
  }) {
    return _repository.signUp(email: email, senha: senha, nome: nome);
  }
}
