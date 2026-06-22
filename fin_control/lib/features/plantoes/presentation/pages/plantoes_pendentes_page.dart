import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_por_tipo_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_list_item.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantoes_totalizador_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_mes_header.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_error_section.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/pendentes_empty_section.dart';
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
  final _currencyFmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  List<Servico> _pendentes = [];
  bool _isLoading = true;
  String? _erro;

  String get _userId => Supabase.instance.client.auth.currentUser?.id ?? (throw StateError('Não autenticado'));

  @override
  void initState() { super.initState(); _loadPendentes(); }

  Future<void> _loadPendentes() async {
    setState(() { _isLoading = true; _erro = null; });
    try {
      final data = widget.tipoServico != null
          ? await _buscarPendentesPorTipo(_userId, widget.tipoServico!.id)
          : await _buscarPendentes(_userId);
      if (mounted) setState(() { _pendentes = data; _isLoading = false; });
    } catch (e) { if (mounted) setState(() { _erro = e.toString(); _isLoading = false; }); }
  }

  void _abrirRecebimento(Servico servico) {
    Navigator.pushNamed(context, AppRoutes.registrarRecebimento, arguments: servico)
        .then((_) => _loadPendentes());
  }

  Map<String, List<Servico>> _agruparPorMes(List<Servico> lista) {
    final sorted = [...lista]..sort((a, b) => b.data.compareTo(a.data));
    final map = <String, List<Servico>>{};
    for (final s in sorted) { map.putIfAbsent(DateFormat('MMMM yyyy', 'pt_BR').format(s.data), () => []).add(s); }
    return map;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(
      automaticallyImplyLeading: false, backgroundColor: Colors.transparent, elevation: 0,
      iconTheme: const IconThemeData(color: AppColors.onSurface),
      title: Text(
        widget.tipoServico != null ? 'Plantões — ${widget.tipoServico!.nome}' : 'Plantões Pendentes',
        style: AppTypography.headline.copyWith(fontSize: 20),
      ),
    ),
    body: _buildBody(),
    bottomNavigationBar: const BottomNavBarOrganism(currentIndex: 2),
  );

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_erro != null) return PendentesErrorSection(erro: _erro!, onRetry: _loadPendentes);
    if (_pendentes.isEmpty) return const PendentesEmptySection();
    final total = _pendentes.where((s) => s.status == StatusServico.pendente).fold(0.0, (s, v) => s + v.valorLiquidoPrevisto);
    final grupos = _agruparPorMes(_pendentes);
    final items = [
      PlantaesTotalizadorCard(total: total, currencyFmt: _currencyFmt),
      for (final e in grupos.entries) ...[
        PendentesMesHeader(mes: e.key),
        for (final s in e.value) PlantaoListItem(servico: s, currencyFmt: _currencyFmt, onTap: () => _abrirRecebimento(s)),
      ],
      const SizedBox(height: 24),
    ];
    return RefreshIndicator(
      onRefresh: _loadPendentes,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        itemCount: items.length, itemBuilder: (_, i) => items[i],
      ),
    );
  }
}
