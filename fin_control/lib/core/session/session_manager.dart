import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/relatorios/presentation/controllers/relatorios_controller.dart';

/// Gerencia o ciclo de vida da sessão do usuário.
/// Deve ser chamado no logout para limpar todos os estados em cache.
class SessionManager {
  const SessionManager._();

  /// Reseta todos os controllers singleton legados, limpando dados do usuário anterior.
  /// (Os estados do Riverpod devem ser invalidados via ProviderContainer/ProviderScope no logout).
  static void resetAllControllers() {
    // Reset Relatórios (migrará no Lote 3)
    if (getIt.isRegistered<RelatoriosController>()) {
      getIt<RelatoriosController>().reset();
    }
  }
}
