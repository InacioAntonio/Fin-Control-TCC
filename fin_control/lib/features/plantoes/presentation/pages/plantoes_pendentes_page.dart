import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/controllers/plantoes_historico_controller.dart';
import 'package:fin_control/features/plantoes/presentation/extensions/status_servico_extension.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_list_item.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantoes_totalizador_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_mes_header.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_error_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_empty_section.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';
import 'package:fin_control/shared/mixins/authenticated_user_mixin.dart';
import 'package:intl/intl.dart';

class PlantoesPendentesPage extends StatefulWidget {
  final TipoServico? tipoServico;
  const PlantoesPendentesPage({super.key, this.tipoServico});
  @override
  State<PlantoesPendentesPage> createState() => _PlantoesPendentesPageState();
}

class _PlantoesPendentesPageState extends State<PlantoesPendentesPage>
    with AuthenticatedUserMixin {
  final _controller = getIt<PlantoesHistoricoController>();
  final _searchCtrl = TextEditingController();
  final _currencyFmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => _controller.setBusca(_searchCtrl.text));
    _controller.addListener(_onStateChanged);
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final userId = await getUserId();
      await _controller.carregarServicos(
        userId,
        tipoServicoId: widget.tipoServico?.id,
      );
    } catch (_) {
      if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _controller.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _recarregar() async {
    try {
      final userId = await getUserId();
      await _controller.carregarServicos(
        userId,
        tipoServicoId: widget.tipoServico?.id,
      );
    } catch (_) {
      if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  void _abrirRecebimento(Servico servico) {
    Navigator.pushNamed(
      context,
      AppRoutes.registrarRecebimento,
      arguments: servico,
    ).then((_) => _recarregar());
  }

  Map<String, List<Servico>> _agruparPorMes(List<Servico> lista) {
    final sorted = [...lista]..sort((a, b) => b.data.compareTo(a.data));
    final map = <String, List<Servico>>{};
    for (final s in sorted) {
      map
          .putIfAbsent(
            DateFormat('MMMM yyyy', 'pt_BR').format(s.data),
            () => [],
          )
          .add(s);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.state;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: widget.tipoServico != null,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
        title: Text(
          widget.tipoServico != null
              ? 'Plantões — ${widget.tipoServico!.nome}'
              : 'Histórico de Plantões',
          style: AppTypography.headline.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: switch (state) {
        PlantoesHistoricoLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
        PlantoesHistoricoFailure(:final message) => PendentesErrorSection(
          erro: message,
          onRetry: _recarregar,
        ),
        PlantoesHistoricoEmpty() => const PendentesEmptySection(),
        PlantoesHistoricoSuccess(:final filtrados, :final todos) => _buildBody(
          filtrados,
          todos,
        ),
      },
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 2),
    );
  }

  Widget _buildBody(List<Servico> filtrados, List<Servico> todos) {
    final total = filtrados.fold(0.0, (s, v) => s + v.valorLiquidoPrevisto);
    final grupos = _agruparPorMes(filtrados);

    final items = <Widget>[
      _buildSearchBar(),
      const SizedBox(height: 12),
      _buildStatusChips(),
      const SizedBox(height: 16),
      PlantaesTotalizadorCard(total: total, currencyFmt: _currencyFmt),
    ];

    if (filtrados.isEmpty) {
      items.add(
        Padding(
          padding: const EdgeInsets.only(top: 48),
          child: Center(
            child: Text(
              'Nenhum plantão com os filtros atuais.',
              style: AppTypography.body.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    } else {
      for (final e in grupos.entries) {
        items.add(PendentesMesHeader(mes: e.key));
        for (final s in e.value) {
          items.add(
            PlantaoListItem(
              servico: s,
              currencyFmt: _currencyFmt,
              onTap: () => _abrirRecebimento(s),
            ),
          );
        }
      }
    }
    items.add(const SizedBox(height: 24));

    return RefreshIndicator(
      onRefresh: _recarregar,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        itemCount: items.length,
        itemBuilder: (_, i) => items[i],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchCtrl,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        hintText: 'Buscar por hospital, instituição...',
        hintStyle: AppTypography.body.copyWith(color: AppColors.placeholder),
        prefixIcon: const Icon(Icons.search, color: AppColors.outline),
        suffixIcon: _searchCtrl.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, color: AppColors.outline),
                onPressed: () => _searchCtrl.clear(),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }

  Widget _buildStatusChips() {
    const allStatuses = StatusServico.values;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip(
            label: 'Todos',
            selected:
                _controller.state is PlantoesHistoricoSuccess &&
                (_controller.state as PlantoesHistoricoSuccess).filtroStatus ==
                    null,
            onTap: () => _controller.setFiltroStatus(null),
          ),
          for (final status in allStatuses)
            _buildChip(
              label: status.label,
              backgroundColor: status.bgColor,
              selectedColor: status.textColor,
              selected:
                  _controller.state is PlantoesHistoricoSuccess &&
                  (_controller.state as PlantoesHistoricoSuccess)
                          .filtroStatus ==
                      status,
              onTap: () => _controller.setFiltroStatus(status),
            ),
        ],
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Color? backgroundColor,
    Color? selectedColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(
          label,
          style: AppTypography.label.copyWith(
            color: selected
                ? (selectedColor ?? AppColors.onPrimary)
                : AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: backgroundColor ?? AppColors.primary,
        backgroundColor: AppColors.surfaceContainerHigh,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
