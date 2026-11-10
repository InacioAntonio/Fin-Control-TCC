import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_resumo_card.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_skeleton_card.dart';

class UltimosPlantoesSection extends StatefulWidget {
  final IServicoRepository repository;
  final Usuario usuario;
  final ValueNotifier<int> refreshNotifier;

  const UltimosPlantoesSection({
    super.key,
    required this.repository,
    required this.usuario,
    required this.refreshNotifier,
  });

  @override
  State<UltimosPlantoesSection> createState() => _UltimosPlantoesSectionState();
}

class _UltimosPlantoesSectionState extends State<UltimosPlantoesSection> {
  List<Servico> _plantoes = [];
  bool _isLoading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarPlantoes();
    widget.refreshNotifier.addListener(_carregarPlantoes);
  }

  Future<void> _carregarPlantoes() async {
    setState(() {
      _isLoading = true;
      _erro = null;
    });

    try {
      final data = await widget.repository.buscarUltimos(
        widget.usuario.id,
        limite: 5,
      );
      if (mounted) {
        setState(() {
          _plantoes = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = mensagemAmigavel(e);
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    widget.refreshNotifier.removeListener(_carregarPlantoes);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ÚLTIMOS PLANTÕES',
              style: AppTypography.label.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.plantoesPendentes),
              child: const Text('Ver todos →'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isLoading)
          _buildSkeleton()
        else if (_erro != null)
          _buildError()
        else if (_plantoes.isEmpty)
          _buildEmpty()
        else
          _buildList(),
      ],
    );
  }

  Widget _buildSkeleton() {
    return Column(
      children: List.generate(3, (_) => const PlantaoSkeletonCard()),
    );
  }

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Nenhum plantão registrado ainda',
        textAlign: TextAlign.center,
        style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 32),
          const SizedBox(height: 8),
          Text(
            'Erro ao carregar plantões',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.error),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _carregarPlantoes,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return Column(
      children: _plantoes.map((p) => PlantaoResumoCard(servico: p)).toList(),
    );
  }
}
