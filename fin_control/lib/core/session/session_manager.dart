import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/relatorios/presentation/controllers/relatorios_controller.dart';

/// Gerencia o ciclo de vida da sessão do usuário.
/// Deve ser chamado no logout para limpar todos os estados em cache.
class SessionManager {
  const SessionManager._();

  /// Reseta todos os controllers singleton, limpando dados do usuário anterior.
  /// Isso garante isolamento de dados entre sessões de usuários diferentes.
  static void resetAllControllers() {
    // Reset Dashboard
    if (getIt.isRegistered<DashboardController>()) {
      getIt<DashboardController>().reset();
    }

    // Reset Relatórios
    if (getIt.isRegistered<RelatoriosController>()) {
      getIt<RelatoriosController>().reset();
    }
  }
}
