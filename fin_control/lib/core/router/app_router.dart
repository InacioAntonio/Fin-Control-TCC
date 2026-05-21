import 'package:flutter/material.dart';
import 'package:fin_control/features/auth/presentation/pages/login_page.dart';
import 'package:fin_control/features/auth/presentation/pages/register_page.dart';
import 'package:fin_control/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:fin_control/features/despesas/presentation/pages/despesas_page.dart';
import 'package:fin_control/features/despesas/presentation/pages/categorias_page.dart';
import 'package:fin_control/features/plantoes/presentation/pages/tipos_servico_page.dart';
import 'package:fin_control/features/plantoes/presentation/pages/divergencias_page.dart';
import 'package:fin_control/features/relatorios/presentation/pages/relatorios_page.dart';

abstract class AppRoutes {
  static const login = '/login';
  static const register = '/register';
  static const dashboard = '/dashboard';
  static const despesas = '/despesas';
  static const despesasCategorias = '/despesas/categorias';
  static const plantoes = '/plantoes';
  static const plantoesDivergencias = '/plantoes/divergencias';
  static const relatorios = '/relatorios';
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
      case AppRoutes.plantoesDivergencias:
        return MaterialPageRoute(builder: (_) => const DivergenciasPage());
      case AppRoutes.relatorios:
        return MaterialPageRoute(builder: (_) => const RelatoriosPage());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('Rota não encontrada: ${settings.name}')),
          ),
        );
    }
  }
}
