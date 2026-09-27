import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_divergencias_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_body.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/divergencia_segment_control.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/contestar_divergencia_sheet.dart';
import 'package:intl/intl.dart';

class DivergenciasPage extends StatefulWidget {
  const DivergenciasPage({super.key});

  @override
  State<DivergenciasPage> createState() => _DivergenciasPageState();
}

class _DivergenciasPageState extends State<DivergenciasPage> {
  final _buscarDivergencias = getIt<BuscarDivergenciasUseCase>();
  final _searchCtrl = TextEditingController();
  final _currencyFmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  final _dateFmt = DateFormat("dd 'de' MMM, yyyy", 'pt_BR');
  List<Servico> _divergencias = [];
  List<Servico> _filtradas = [];
  bool _isLoading = true;
  String? _erro;
  var _segmento = DivergenciaSegmento.pendentes;

  String get _userId =>
      Supabase.instance.client.auth.currentUser?.id ??
      (throw StateError('Não autenticado'));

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
      final dados = await _buscarDivergencias(_userId);
      if (mounted) setState(() => _divergencias = dados);
      _filtrar();
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar as divergências.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filtrar() {
    var lista = _divergencias
        .where(
          (s) => _segmento == DivergenciaSegmento.pendentes
              ? s.status == StatusServico.divergente ||
                    s.status == StatusServico.pagoParcial
              : s.status == StatusServico.pago,
        )
        .toList();
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      lista = lista
          .where(
            (s) =>
                s.tipo.nome.toLowerCase().contains(q) ||
                (s.tipo.local?.toLowerCase().contains(q) ?? false) ||
                _dateFmt.format(s.data).toLowerCase().contains(q) ||
                (s.notaFiscal?.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }
    setState(() => _filtradas = lista);
  }

  double get _totalDivergente =>
      _filtradas.fold(0, (sum, s) => sum + s.diferenca.abs());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          'Controle de\nDivergências',
          textAlign: TextAlign.center,
          style: AppTypography.titleLg.copyWith(
            color: AppColors.primary,
            height: 1.2,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: AppColors.primary),
            onPressed: _carregar,
          ),
        ],
      ),
      body: DivergenciaBody(
        isLoading: _isLoading,
        erro: _erro,
        filtradas: _filtradas,
        searchCtrl: _searchCtrl,
        segmento: _segmento,
        totalFormatado: _currencyFmt.format(_totalDivergente),
        onSegmentChanged: (seg) {
          setState(() => _segmento = seg);
          _filtrar();
        },
        onRetry: _carregar,
        onContestar: _contestar,
        onDetalhes: _verDetalhes,
      ),
    );
  }

  void _contestar(Servico servico) {
    showModalBottomSheet(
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
