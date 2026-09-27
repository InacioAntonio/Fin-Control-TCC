import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/relatorios/presentation/controllers/relatorios_controller.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/loading_view.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/error_view.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/filtros_section.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/resumo_cards_section.dart';
import 'package:fin_control/features/relatorios/presentation/widgets/tabela_itens_section.dart';

class RelatoriosPage extends StatefulWidget {
  const RelatoriosPage({super.key});

  @override
  State<RelatoriosPage> createState() => _RelatoriosPageState();
}

class _RelatoriosPageState extends State<RelatoriosPage> with AutomaticKeepAliveClientMixin {
  late final RelatoriosController _controller;
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() { super.initState(); _controller = getIt<RelatoriosController>(); _controller.addUniqueListener(_onStateChanged); _controller.resetMesSelecionado(); _verificarECarregarDados(); }

  @override
  void dispose() { _controller.removeUniqueListener(_onStateChanged); super.dispose(); }

  void _onStateChanged() { if (mounted) setState(() {}); }

  Future<void> _verificarECarregarDados() async {
    final usuario = await _getUsuarioAtual();
    if (usuario == null) { if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login); return; }
    if (_controller.state is RelatoriosStateLoading || !_controller.dadosPertencem(usuario.id, _controller.mesSelecionado)) {
      await _controller.carregarRelatorios(usuario.id);
    }
  }

  void _mudarMes(DateTime mes) { _controller.selecionarMes(mes); _verificarECarregarDados(); }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Relatórios',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
      ),
      body: switch (_controller.state) {
        RelatoriosStateLoading() => const LoadingView(),
        RelatoriosStateFailure(:final message) => ErrorView(message: message, onRetry: _verificarECarregarDados),
        RelatoriosStateSuccess(:final relatorioDespesas, :final relatorioPlantoes) when relatorioDespesas != null && relatorioPlantoes != null =>
          SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FiltrosSection(mesSelecionado: _controller.mesSelecionado, onMesChanged: _mudarMes), const SizedBox(height: 24),
            ResumoCardsSection(relatorioDespesas: relatorioDespesas, relatorioPlantoes: relatorioPlantoes), const SizedBox(height: 24),
            TabelaItensSection(relatorio: relatorioDespesas),
          ])),
        _ => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Não foi possível carregar o relatório completo.'),
          TextButton(onPressed: _verificarECarregarDados, child: const Text('Tentar novamente')),
        ])),
      },
    );
  }
}
