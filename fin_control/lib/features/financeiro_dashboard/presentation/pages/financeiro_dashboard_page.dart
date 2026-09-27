import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/controllers/financeiro_dashboard_controller.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/financeiro_loading_view.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/financeiro_empty_view.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/saldo_mes_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/graficos_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/meta_economia_section.dart';
import 'package:fin_control/features/financeiro_dashboard/presentation/widgets/financeiro_error_view.dart';

class FinanceiroDashboardPage extends StatefulWidget {
  const FinanceiroDashboardPage({super.key});

  @override
  State<FinanceiroDashboardPage> createState() => _FinanceiroDashboardPageState();
}

class _FinanceiroDashboardPageState extends State<FinanceiroDashboardPage> {
  late final FinanceiroDashboardController _controller;
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();

  @override
  void initState() {
    super.initState();
    _controller = getIt<FinanceiroDashboardController>();
    _controller.addListener(_onStateChanged);
    _controller.resetParaMesAtual();
    _carregarDados();
  }

  @override
  void dispose() { _controller.removeListener(_onStateChanged); super.dispose(); }

  void _onStateChanged() { if (mounted) setState(() {}); }

  Future<void> _carregarDados() async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) { if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login); return; }
    await _controller.carregarDashboard(usuario.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'Financeiro',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.onSurface),
      ),
      body: switch (_controller.state) {
        FinanceiroDashboardLoading() => const FinanceiroLoadingView(),
        FinanceiroDashboardEmpty(:final mes, :final ano) => FinanceiroEmptyView(mes: mes, ano: ano),
        FinanceiroDashboardFailure(:final message) => FinanceiroErrorView(message: message, onRetry: _carregarDados),
        FinanceiroDashboardSuccess(:final data, :final mes, :final ano) =>
          RefreshIndicator(onRefresh: _carregarDados, child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SaldoMesSection(totalReceitas: data.totalReceitas, totalDespesas: data.totalDespesas, mes: mes, ano: ano,
                  onMesAnterior: _controller.irParaMesAnterior,
                  onProximoMes: _controller.podeAvancarMes ? _controller.irParaProximoMes : null),
              const SizedBox(height: 20),
              GraficosSection(
                despesasPorCategoria: data.despesasPorCategoria,
                receitasPorHospital: data.receitasPorHospital,
                mes: mes,
                ano: ano,
                onMesAnterior: _controller.irParaMesAnterior,
                onProximoMes: _controller.podeAvancarMes ? _controller.irParaProximoMes : null,
              ),
              const SizedBox(height: 20),
              MetaEconomiaSection(meta: data.meta, economiaAtual: data.saldo,
                  onSalvarMeta: (valorMeta, percentualAlerta, nome) => _controller.salvarMeta(valorMeta: valorMeta, percentualAlerta: percentualAlerta, nome: nome)),
            ]))),
      },
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 4),
    );
  }
}
