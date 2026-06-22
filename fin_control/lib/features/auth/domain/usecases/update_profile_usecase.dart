import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';

class UpdateProfileUseCase {
  final AuthRepository _repository;

  const UpdateProfileUseCase(this._repository);

  Future<void> call({required String nome, String? avatarPath}) {
    return _repository.updateProfile(nome: nome, avatarPath: avatarPath);
  }
}
