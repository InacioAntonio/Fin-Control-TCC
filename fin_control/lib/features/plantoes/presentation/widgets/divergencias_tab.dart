import 'package:flutter/material.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_divergencias_usecase.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_search_bar.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_total_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_item_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/contestar_divergencia_sheet.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_error_view.dart';
import 'package:fin_control/shared/mixins/authenticated_user_mixin.dart';
import 'package:intl/intl.dart';

class DivergenciasTab extends StatefulWidget {
  const DivergenciasTab({super.key});

  @override
  State<DivergenciasTab> createState() => _DivergenciasTabState();
}

class _DivergenciasTabState extends State<DivergenciasTab>
    with AuthenticatedUserMixin {
  final _buscarDivergencias = getIt<BuscarDivergenciasUseCase>();
  final _searchCtrl = TextEditingController();
  final _currencyFmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  final _dateFmt = DateFormat("dd 'de' MMM, yyyy", 'pt_BR');
  List<Servico> _divergencias = [];
  List<Servico> _filtradas = [];
  bool _isLoading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
    _searchCtrl.addListener(_filtrar);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _isLoading = true;
      _erro = null;
    });
    try {
      final userId = await getUserId();
      final dados = await _buscarDivergencias(userId);
      if (mounted) setState(() => _divergencias = dados);
      _filtrar();
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _filtrar() {
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() => _filtradas = _divergencias);
      return;
    }
    setState(() {
      _filtradas = _divergencias
          .where(
            (s) =>
                s.tipo.nome.toLowerCase().contains(query) ||
                (s.tipo.local?.toLowerCase().contains(query) ?? false) ||
                _dateFmt.format(s.data).toLowerCase().contains(query) ||
                (s.notaFiscal?.toLowerCase().contains(query) ?? false),
          )
          .toList();
    });
  }

  double get _totalDivergente =>
      _filtradas.fold(0, (sum, s) => sum + s.diferenca.abs());

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_erro != null) return DivergenciaErrorView(onRetry: _carregar);

    return Column(
      children: [
        DivergenciaSearchBar(controller: _searchCtrl),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              DivergenciaTotalCard(
                totalFormatado: _currencyFmt.format(_totalDivergente),
                quantidadeAfetados: _filtradas.length,
              ),
              const SizedBox(height: 16),
              if (_filtradas.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: Center(
                    child: Text(
                      _searchCtrl.text.isNotEmpty
                          ? 'Nenhum resultado para "${_searchCtrl.text}"'
                          : 'Nenhuma divergência encontrada.\nRegistre um recebimento com valor diferente do esperado para gerar divergências.',
                      textAlign: TextAlign.center,
                      style: AppTypography.body.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                ..._filtradas.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DivergenciaItemCard(
                      servico: s,
                      onContestar: () => _contestar(s),
                      onDetalhes: () => _verDetalhes(s),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _contestar(Servico servico) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContestarDivergenciaSheet(servico: servico),
    );
  }

  void _verDetalhes(Servico servico) {
    Navigator.pushNamed(
      context,
      AppRoutes.registrarRecebimento,
      arguments: servico,
    ).then((_) => _carregar());
  }
}
