import 'package:flutter/material.dart';
import 'package:fin_control/features/auth/presentation/pages/login_page.dart';
import 'package:fin_control/features/auth/presentation/pages/register_page.dart';
import 'package:fin_control/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:fin_control/features/despesas/presentation/pages/despesas_page.dart';
import 'package:fin_control/features/despesas/presentation/pages/categorias_page.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/presentation/pages/recebimentos_plantao_page.dart';
import 'package:fin_control/features/plantoes/presentation/pages/tipos_servico_page.dart';
import 'package:fin_control/features/plantoes/presentation/pages/divergencias_page.dart';
import 'package:fin_control/features/plantoes/presentation/pages/plantoes_pendentes_page.dart';
import 'package:fin_control/features/plantoes/presentation/pages/importar_plantoes_page.dart';
import 'package:fin_control/features/relatorios/presentation/pages/relatorios_page.dart';
import 'package:fin_control/features/relatorios/presentation/pages/exportar_relatorios_page.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/pages/financeiro_dashboard_page.dart';
import 'package:fin_control/features/plantoes/presentation/pages/servicos_page.dart';
import 'package:fin_control/features/auth/presentation/pages/profile_page.dart';

abstract class AppRoutes {
  static const login = '/login';
  static const register = '/register';
  static const dashboard = '/dashboard';
  static const despesas = '/despesas';
  static const despesasCategorias = '/despesas/categorias';
  static const plantoes = '/plantoes';
  static const plantoesPendentes = '/plantoes/pendentes';
  static const registrarRecebimento = '/plantoes/registrar-recebimento';
  static const plantoesDivergencias = '/plantoes/divergencias';
  static const importarPlantoes = '/plantoes/importar';
  static const relatorios = '/relatorios';
  static const exportarRelatorios = '/relatorios/exportar';
  static const financeiroDashboard = '/financeiro-dashboard';
  static const servicos = '/servicos';
  static const profile = '/profile';
}

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => const LoginPage());
      case AppRoutes.register:
        return MaterialPageRoute(builder: (_) => const RegisterPage());
      case AppRoutes.dashboard:
        return MaterialPageRoute(builder: (_) => const DashboardPage());
      case AppRoutes.despesas:
        return MaterialPageRoute(builder: (_) => const DespesasPage());
      case AppRoutes.despesasCategorias:
        return MaterialPageRoute(builder: (_) => const CategoriasPage());
      case AppRoutes.plantoes:
        return MaterialPageRoute(builder: (_) => const TiposServicoPage());
      case AppRoutes.registrarRecebimento:
        final args = settings.arguments;
        if (args is! Servico) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Erro: serviço não informado')),
            ),
          );
        }
        return MaterialPageRoute(
          builder: (_) => RecebimentosPlantaoPage(servico: args),
        );
      case AppRoutes.plantoesPendentes:
        final tipoServico = settings.arguments is TipoServico
            ? settings.arguments as TipoServico
            : null;
        return MaterialPageRoute(
          builder: (_) => PlantoesPendentesPage(tipoServico: tipoServico),
        );
      case AppRoutes.plantoesDivergencias:
        return MaterialPageRoute(builder: (_) => const DivergenciasPage());
      case AppRoutes.relatorios:
        return MaterialPageRoute(builder: (_) => const RelatoriosPage());
      case AppRoutes.exportarRelatorios:
        final mes = settings.arguments is DateTime
            ? settings.arguments as DateTime
            : DateTime.now();
        return MaterialPageRoute(
          builder: (_) => ExportarRelatoriosPage(mesPadrao: mes),
        );
      case AppRoutes.financeiroDashboard:
        return MaterialPageRoute(
          builder: (_) => const FinanceiroDashboardPage(),
        );
      case AppRoutes.importarPlantoes:
        return MaterialPageRoute(builder: (_) => const ImportarPlantoesPage());
      case AppRoutes.servicos:
        return MaterialPageRoute(builder: (_) => const ServicosPage());
      case AppRoutes.profile:
        return MaterialPageRoute(builder: (_) => const ProfilePage());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('Rota não encontrada: ${settings.name}')),
          ),
        );
    }
  }
}
