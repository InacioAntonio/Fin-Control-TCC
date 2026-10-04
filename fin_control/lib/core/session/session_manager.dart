import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/controllers/financeiro_dashboard_controller.dart';
import 'package:fin_control/features/plantoes/presentation/controllers/plantoes_historico_controller.dart';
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

    // Reset Financeiro Dashboard
    if (getIt.isRegistered<FinanceiroDashboardController>()) {
      getIt<FinanceiroDashboardController>().reset();
    }

    // Reset Histórico de Plantões
    if (getIt.isRegistered<PlantoesHistoricoController>()) {
      getIt<PlantoesHistoricoController>().reset();
    }

    // Reset Relatórios
    if (getIt.isRegistered<RelatoriosController>()) {
      getIt<RelatoriosController>().reset();
    }
  }
}
