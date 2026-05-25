import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';

mixin AuthenticatedUserMixin {
  Future<String> getUserId() async {
    final user = await getIt<GetUsuarioAtualUseCase>()();
    if (user == null) throw StateError('Usuário não autenticado');
    return user.id;
  }
}
