import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';

/// Decide a rota de entrada do app: dashboard quando já existe sessão
/// válida (auto-login) e login caso contrário.
///
/// Qualquer falha ao consultar a sessão cai no login — nunca bloqueia a
/// abertura do app.
Future<String> resolverRotaInicial(
  GetUsuarioAtualUseCase getUsuarioAtual,
) async {
  try {
    final usuario = await getUsuarioAtual();
    return usuario == null ? AppRoutes.login : AppRoutes.dashboard;
  } catch (_) {
    return AppRoutes.login;
  }
}
