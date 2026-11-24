import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/core/reactive/financeiro_sync_bridge.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/extensions/status_servico_extension.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_empty_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_error_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_mes_header.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_list_item.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantoes_totalizador_card.dart';
import 'package:fin_control/shared/widgets/molecules/clinical_app_bar.dart';
import 'package:fin_control/shared/widgets/organisms/bottom_nav_bar_organism.dart';

class PlantoesPendentesPage extends ConsumerStatefulWidget {
  final TipoServico? tipoServico;
  const PlantoesPendentesPage({super.key, this.tipoServico});

  @override
  ConsumerState<PlantoesPendentesPage> createState() =>
      _PlantoesPendentesPageState();
}

class _PlantoesPendentesPageState extends ConsumerState<PlantoesPendentesPage> {
  final _searchCtrl = TextEditingController();
  final _currencyFmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    ref
        .read(plantoesPendentesProvider(widget.tipoServico?.id).notifier)
        .setBusca(_searchCtrl.text);
  }

  void _abrirRecebimento(Servico servico) {
    Navigator.pushNamed(
      context,
      AppRoutes.registrarRecebimento,
      arguments: servico,
    ).then((_) => notificarMutacaoFinanceira(ref));
  }

  /// Agrupa pela competência (`mesReferencia`), igual a Home, Financeiro e
  /// Relatórios (docs/RULES.md, R5).
  Map<String, List<Servico>> _agruparPorMes(List<Servico> lista) {
    final sorted = [...lista]
      ..sort((a, b) {
        final porMes = b.mesReferencia.compareTo(a.mesReferencia);
        return porMes != 0 ? porMes : b.data.compareTo(a.data);
      });
    final map = <String, List<Servico>>{};
    for (final s in sorted) {
      map
          .putIfAbsent(
            DateFormat('MMMM yyyy', 'pt_BR').format(s.mesReferencia),
            () => [],
          )
          .add(s);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final plantoesAsync = ref.watch(
      plantoesPendentesProvider(widget.tipoServico?.id),
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: ClinicalAppBar(
        showBackButton: widget.tipoServico != null,
        title: widget.tipoServico != null
            ? 'Plantões — ${widget.tipoServico!.nome}'
            : 'Histórico de Plantões',
        actions: [
          IconButton(
            tooltip: 'Importar',
            icon: const Icon(Icons.upload_file_outlined),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.importarPlantoes),
          ),
        ],
      ),
      body: plantoesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (erro, _) => PendentesErrorSection(
          erro: mensagemAmigavel(erro),
          onRetry: () => ref
              .read(plantoesPendentesProvider(widget.tipoServico?.id).notifier)
              .recarregar(),
        ),
        data: _buildBody,
      ),
      bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 2),
    );
  }

  Widget _buildBody(PlantoesPendentesState state) {
    final filtrados = state.filtrados;
    final grupos = _agruparPorMes(filtrados);

    final items = <Widget>[
      _buildSearchBar(),
      const SizedBox(height: 12),
      _buildStatusChips(state.filtroStatus),
      const SizedBox(height: 16),
      PlantoesTotalizadorCard(
        totais: state.totais,
        filtroStatus: state.filtroStatus,
        buscaAtiva: state.busca.trim().isNotEmpty,
        currencyFmt: _currencyFmt,
      ),
    ];

    if (filtrados.isEmpty) {
      items.add(PendentesEmptySection(porFiltro: state.todos.isNotEmpty));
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
      onRefresh: () => ref
          .read(plantoesPendentesProvider(widget.tipoServico?.id).notifier)
          .recarregar(),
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
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }

  Widget _buildStatusChips(StatusServico? filtroAtual) {
    const allStatuses = StatusServico.values;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip(
            label: 'TODOS',
            selected: filtroAtual == null,
            onTap: () => ref
                .read(
                  plantoesPendentesProvider(widget.tipoServico?.id).notifier,
                )
                .setFiltroStatus(null),
          ),
          for (final status in allStatuses)
            _buildChip(
              label: status.label,
              backgroundColor: status.bgColor,
              selectedColor: status.textColor,
              selected: filtroAtual == status,
              onTap: () => ref
                  .read(
                    plantoesPendentesProvider(widget.tipoServico?.id).notifier,
                  )
                  .setFiltroStatus(status),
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
