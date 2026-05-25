import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_por_tipo_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_list_item.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantoes_totalizador_card.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:intl/intl.dart';

class PlantoesPendentesPage extends StatefulWidget {
  final TipoServico? tipoServico;

  const PlantoesPendentesPage({super.key, this.tipoServico});

  @override
  State<PlantoesPendentesPage> createState() => _PlantoesPendentesPageState();
}

class _PlantoesPendentesPageState extends State<PlantoesPendentesPage> {
  final _buscarPendentes = getIt<BuscarPendentesUseCase>();
  final _buscarPendentesPorTipo = getIt<BuscarPendentesPorTipoUseCase>();
  final _getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
  final _currencyFmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  List<Servico> _pendentes = [];
  bool _isLoading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _loadPendentes();
  }

  Future<void> _loadPendentes() async {
    setState(() {
      _isLoading = true;
      _erro = null;
    });
    try {
      final usuario = await _getUsuarioAtual();
      if (usuario == null) throw StateError('Usuário não autenticado');
      final List<Servico> data;
      if (widget.tipoServico != null) {
        data = await _buscarPendentesPorTipo(
          usuario.id,
          widget.tipoServico!.id,
        );
      } else {
        data = await _buscarPendentes(usuario.id);
      }
      if (mounted) {
        setState(() {
          _pendentes = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _abrirRecebimento(Servico servico) {
    Navigator.pushNamed(
      context,
      AppRoutes.registrarRecebimento,
      arguments: servico,
    ).then((_) => _loadPendentes());
  }

  Map<String, List<Servico>> _agruparPorMes(List<Servico> lista) {
    final sorted = [...lista]..sort((a, b) => b.data.compareTo(a.data));
    final map = <String, List<Servico>>{};
    for (final s in sorted) {
      final chave = DateFormat('MMMM yyyy', 'pt_BR').format(s.data);
      map.putIfAbsent(chave, () => []).add(s);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: _buildAppBar(),
      body: _buildBody(),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 2),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final titulo = widget.tipoServico != null
        ? 'Plantões — ${widget.tipoServico!.nome}'
        : 'Plantões Pendentes';
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppColors.onSurface),
      title: Text(titulo, style: AppTypography.headline.copyWith(fontSize: 20)),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_erro != null) {
      return _ErrorSection(erro: _erro!, onRetry: _loadPendentes);
    }
    if (_pendentes.isEmpty) return const _EmptySection();

    final grupos = _agruparPorMes(_pendentes);
    final totalAReceber = _pendentes
        .where((s) => s.status == StatusServico.pendente)
        .fold(0.0, (sum, s) => sum + s.valorLiquidoPrevisto);

    final items = <Widget>[
      PlantaesTotalizadorCard(total: totalAReceber, currencyFmt: _currencyFmt),
      ...grupos.entries.expand(
        (entry) => [
          _MesHeader(mes: entry.key),
          ...entry.value.map(
            (s) => PlantaoListItem(
              servico: s,
              currencyFmt: _currencyFmt,
              onTap: () => _abrirRecebimento(s),
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
    ];

    return RefreshIndicator(
      onRefresh: _loadPendentes,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        itemCount: items.length,
        itemBuilder: (_, i) => items[i],
      ),
    );
  }
}

class _MesHeader extends StatelessWidget {
  final String mes;

  const _MesHeader({required this.mes});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Text(
        mes.toUpperCase(),
        style: AppTypography.label.copyWith(
          color: AppColors.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _ErrorSection extends StatelessWidget {
  final String erro;
  final VoidCallback onRetry;

  const _ErrorSection({required this.erro, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 16),
            Text(
              'Erro ao carregar plantões',
              style: AppTypography.title.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: AppColors.secondary.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 16),
          Text(
            'Nenhum plantão pendente',
            style: AppTypography.title.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Todos os recebimentos estão em dia!',
            style: AppTypography.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
