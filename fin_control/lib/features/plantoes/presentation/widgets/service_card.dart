import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/shared/widgets/atoms/service_tag.dart';
import 'package:fin_control/shared/widgets/molecules/service_header.dart';
import 'package:fin_control/shared/widgets/molecules/service_footer.dart';

class ServiceCard extends StatelessWidget {
  final TipoServico tipoServico;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onRegistrarPlantao;
  final VoidCallback? onRegistrarReceita;
  final VoidCallback? onVerPendentes;

  const ServiceCard({
    super.key,
    required this.tipoServico,
    required this.onEdit,
    required this.onDelete,
    this.onRegistrarPlantao,
    this.onRegistrarReceita,
    this.onVerPendentes,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Decorative BG element
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(100),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header com título, ícone e botões de ação
                ServiceHeader(
                  nome: tipoServico.nome,
                  local: tipoServico.local,
                  onEdit: onEdit,
                  onDelete: onDelete,
                ),

                const SizedBox(height: 16),

                // Tags
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    const ServiceTag(text: 'Cobrança Padrão'),
                    if (tipoServico.valorDesconto > 0)
                      ServiceTag(
                        text: 'Desconto ${tipoServico.valorDesconto.toInt()}%',
                      ),
                  ],
                ),

                const SizedBox(height: 24),

                // Footer com valor e botões
                ServiceFooter(
                  valorBase: tipoServico.valorServico,
                  onRegistrarPlantao: onRegistrarPlantao ?? onRegistrarReceita,
                  onVerPendentes: onVerPendentes,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
