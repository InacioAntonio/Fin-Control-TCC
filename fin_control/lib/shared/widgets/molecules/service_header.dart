import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:fin_control/shared/widgets/atoms/service_action_button.dart';

class ServiceHeader extends StatelessWidget {
  final String nome;
  final String? local;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ServiceHeader({
    super.key,
    required this.nome,
    this.local,
    required this.onEdit,
    required this.onDelete,
  });

  IconData _getIconForServiceName(String name) {
    final n = name.toLowerCase();
    if (n.contains('plant') ||
        n.contains('uti') ||
        n.contains('urg') ||
        n.contains('emerg') ||
        n.contains('hosp') ||
        n.contains('médic') ||
        n.contains('saúde') ||
        n.contains('clínic')) {
      return Icons.local_hospital_outlined;
    }
    if (n.contains('software') || n.contains('dev') || n.contains('código')) {
      return Icons.laptop_mac;
    }
    if (n.contains('design') || n.contains('arte') || n.contains('foto')) {
      return Icons.palette;
    }
    if (n.contains('mentoria') || n.contains('aula') || n.contains('curso')) {
      return Icons.school;
    }
    return Icons.medical_services_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Título e Cliente (expandido)
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nome,
                style: AppTypography.headlineSm.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: AppColors.outline,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      local != null && local!.isNotEmpty
                          ? 'Local: $local'
                          : 'Local não informado',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Botões de ação (editar + deletar) - à esquerda da maleta
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ServiceActionButton(
              icon: Icons.edit_outlined,
              color: AppColors.primary.withValues(alpha: 0.8),
              onPressed: onEdit,
              tooltip: 'Editar Serviço',
              size: 20,
            ),
            ServiceActionButton(
              icon: Icons.delete_outline,
              color: AppColors.error.withValues(alpha: 0.7),
              onPressed: onDelete,
              tooltip: 'Deletar Serviço',
              size: 20,
            ),
          ],
        ),
        const SizedBox(width: 8),
        // Ícone do serviço (maleta) - na posição original à direita
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.15),
            ),
          ),
          child: Icon(
            _getIconForServiceName(nome),
            color: AppColors.primary,
            size: 24,
          ),
        ),
      ],
    );
  }
}
