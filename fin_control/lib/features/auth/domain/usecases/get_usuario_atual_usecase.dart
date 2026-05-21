import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';

class GetUsuarioAtualUseCase {
  final AuthRepository _repository;

  GetUsuarioAtualUseCase(this._repository);

  Future<Usuario?> call() async {
    return await _repository.getUsuarioAtual();
  }
}
